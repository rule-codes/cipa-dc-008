internal import Binary
internal import Byte

extension CIPA.DC.`008` {
    struct Writer {
        let order: Binary.Endianness
        var bytes: [Byte] = []

        init(_ order: Binary.Endianness, capacity: Int) {
            self.order = order
            bytes.reserveCapacity(capacity)
            let mark = Byte(bitPattern: order == .little ? 0x49 : 0x4D)
            bytes.append(mark)
            bytes.append(mark)
            append(UInt16(42))
            append(UInt32(8))
        }
    }
}

extension CIPA.DC.`008`.Writer {
    mutating func append(_ number: some FixedWidthInteger) {
        number.bytes(into: &bytes, endianness: order)
    }

    mutating func put(_ number: some FixedWidthInteger, at offset: Int) {
        let field: [Byte] = number.bytes(endianness: order)
        bytes.replaceSubrange(offset..<(offset + field.count), with: field)
    }

    mutating func align() throws(CIPA.DC.`008`.Error) -> UInt32 {
        if bytes.count % 2 == 1 { bytes.append(Byte(bitPattern: 0)) }
        guard let offset = UInt32(exactly: bytes.count) else { throw .size }
        return offset
    }

    mutating func directory(
        _ directory: CIPA.DC.`008`.Directory,
        as role: CIPA.DC.`008`.Role
    ) throws(CIPA.DC.`008`.Error) -> (start: UInt32, next: Int) {
        let entries = try fields(of: directory, as: role)
        guard let count = UInt16(exactly: entries.count) else { throw .size }
        let start = try align()
        append(count)
        let table = bytes.count
        let next = table + entries.count * 12
        bytes.append(contentsOf: repeatElement(Byte(bitPattern: 0), count: entries.count * 12 + 4))
        for (entry, field) in zip(entries, stride(from: table, to: next, by: 12)) {
            try put(entry, at: field, as: role)
        }
        return (start, next)
    }

    func fields(
        of directory: CIPA.DC.`008`.Directory,
        as role: CIPA.DC.`008`.Role
    ) throws(CIPA.DC.`008`.Error) -> [CIPA.DC.`008`.Entry] {
        var fields = directory
        for entry in directory.entries {
            guard case .blocks(let blocks) = entry.value else { continue }
            guard let tag = role.lengths(of: entry.tag), directory[tag] == nil else { throw .pointer(entry.tag) }
            var lengths: [UInt32] = []
            lengths.reserveCapacity(blocks.count)
            for block in blocks {
                guard let length = UInt32(exactly: block.count) else { throw .size }
                lengths.append(length)
            }
            fields[tag] = .long(lengths)
        }
        return fields.entries
    }

    mutating func put(
        _ entry: CIPA.DC.`008`.Entry,
        at field: Int,
        as role: CIPA.DC.`008`.Role
    ) throws(CIPA.DC.`008`.Error) {
        put(entry.tag.code, at: field)
        switch entry.value {
        case .directory(let directory):
            guard let child = role.child(at: entry.tag) else { throw .pointer(entry.tag) }
            let start = try self.directory(directory, as: child).start
            try put(.long, [start], at: field)

        case .blocks(let blocks):
            var offsets: [UInt32] = []
            offsets.reserveCapacity(blocks.count)
            for block in blocks {
                offsets.append(try align())
                bytes.append(contentsOf: block)
            }
            try put(.long, offsets, at: field)

        case .unknown: throw .kind(entry.tag)
        case _ where CIPA.DC.`008`.Role.points(entry.tag): throw .pointer(entry.tag)
        case .byte(let values): try put(.byte, count: values.count, values, at: field)
        case .ascii(let values): try put(.ascii, count: values.count, values, at: field)
        case .short(let values): try put(.short, values, at: field)
        case .long(let values): try put(.long, values, at: field)
        case .rational(let values): try put(.rational, values, at: field)
        case .undefined(let values): try put(.undefined, count: values.count, values, at: field)
        case .slong(let values): try put(.slong, values, at: field)
        case .srational(let values): try put(.srational, values, at: field)
        case .utf8(let values): try put(.utf8, count: values.count, values, at: field)
        }
    }

    mutating func put<Number: FixedWidthInteger>(
        _ kind: CIPA.DC.`008`.Kind,
        _ numbers: [Number],
        at field: Int
    ) throws(CIPA.DC.`008`.Error) {
        var data: [Byte] = []
        data.reserveCapacity(numbers.count * kind.width)
        for number in numbers { number.bytes(into: &data, endianness: order) }
        try put(kind, count: numbers.count, data, at: field)
    }

    mutating func put<Number: FixedWidthInteger & Sendable>(
        _ kind: CIPA.DC.`008`.Kind,
        _ rationals: [CIPA.DC.`008`.Rational<Number>],
        at field: Int
    ) throws(CIPA.DC.`008`.Error) {
        var data: [Byte] = []
        data.reserveCapacity(rationals.count * kind.width)
        for rational in rationals {
            rational.numerator.bytes(into: &data, endianness: order)
            rational.denominator.bytes(into: &data, endianness: order)
        }
        try put(kind, count: rationals.count, data, at: field)
    }

    mutating func put(
        _ kind: CIPA.DC.`008`.Kind,
        count: Int,
        _ data: [Byte],
        at field: Int
    ) throws(CIPA.DC.`008`.Error) {
        guard let count = UInt32(exactly: count) else { throw .size }
        put(kind.code, at: field + 2)
        put(count, at: field + 4)
        guard data.count > 4 else {
            bytes.replaceSubrange((field + 8)..<(field + 8 + data.count), with: data)
            return
        }
        put(try align(), at: field + 8)
        bytes.append(contentsOf: data)
    }
}

extension CIPA.DC.`008`.Directory {
    var length: Int {
        entries.reduce(into: 7) { length, entry in length += 13 + entry.value.length }
    }
}

extension CIPA.DC.`008`.Value {
    var length: Int {
        switch self {
        case .byte(let values), .ascii(let values), .undefined(let values), .utf8(let values): values.count
        case .short(let values): values.count * 2
        case .long(let values): values.count * 4
        case .slong(let values): values.count * 4
        case .rational(let values): values.count * 8
        case .srational(let values): values.count * 8
        case .directory(let directory): directory.length
        case .blocks(let blocks): blocks.reduce(into: 14) { length, block in length += 9 + block.count }
        case .unknown: 0
        }
    }
}
