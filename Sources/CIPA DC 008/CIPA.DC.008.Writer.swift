internal import Binary
internal import Byte

extension CIPA.DC.`008` {
    struct Writer {
        let order: Binary.Endianness
        private(set) var bytes: [Byte] = []

        init(_ order: Binary.Endianness, capacity: UInt32) {
            self.order = order
            bytes.reserveCapacity(Int(clamping: capacity))
            let mark = Byte(bitPattern: order == .little ? 0x49 : 0x4D)
            bytes.append(mark)
            bytes.append(mark)
            append(UInt16(42))
            append(UInt32(8))
        }
    }
}

extension CIPA.DC.`008`.Writer {
    private var end: UInt32 { UInt32(truncatingIfNeeded: bytes.count) }

    private mutating func append(_ number: some FixedWidthInteger) {
        number.bytes(into: &bytes, endianness: order)
    }

    private mutating func append<Number: FixedWidthInteger>(_ numbers: [Number], length: Int) {
        var data: [Byte] = []
        data.reserveCapacity(length)
        for number in numbers { number.bytes(into: &data, endianness: order) }
        bytes.append(contentsOf: data)
    }

    private mutating func append<Number: FixedWidthInteger & Sendable>(_ rationals: [CIPA.DC.`008`.Rational<Number>]) {
        let order = order
        for rational in rationals {
            rational.numerator.bytes(into: &bytes, endianness: order)
            rational.denominator.bytes(into: &bytes, endianness: order)
        }
    }

    private mutating func align() {
        if !bytes.count.isMultiple(of: 2) { bytes.append(Byte(bitPattern: 0)) }
    }

    mutating func directory(
        _ directory: CIPA.DC.`008`.Directory,
        as role: CIPA.DC.`008`.Role,
        next: UInt32
    ) throws(CIPA.DC.`008`.Error) {
        align()
        var end = try directory.table(after: end).end
        append(UInt16(truncatingIfNeeded: directory.entries.count))
        for entry in directory.entries {
            let place = try entry.place(after: end, as: role)
            field(entry, at: place.start)
            end = place.end
        }
        append(next)
        for entry in directory.entries { try data(of: entry, as: role) }
    }

    private mutating func field(_ entry: CIPA.DC.`008`.Entry, at start: UInt32) {
        let shape = entry.value.shape
        append(entry.tag.code)
        append(shape.kind)
        append(UInt32(truncatingIfNeeded: shape.count))
        guard shape.length <= 4 else { return append(start) }
        values(of: entry.value, at: start)
        for index in 0..<4 where index >= shape.length { bytes.append(Byte(bitPattern: 0)) }
    }

    private mutating func data(
        of entry: CIPA.DC.`008`.Entry,
        as role: CIPA.DC.`008`.Role
    ) throws(CIPA.DC.`008`.Error) {
        switch entry.value {
        case .directory(let directory):
            if let child = role.child(at: entry.tag) { try self.directory(directory, as: child, next: 0) }

        case .blocks(let blocks):
            var offsets: [UInt32] = []
            offsets.reserveCapacity(blocks.count)
            for block in blocks {
                align()
                offsets.append(end)
                bytes.append(contentsOf: block)
            }
            data(of: .long(offsets))

        default: data(of: entry.value)
        }
    }

    private mutating func data(of value: CIPA.DC.`008`.Value) {
        guard value.shape.length > 4 else { return }
        align()
        values(of: value, at: end)
    }

    private mutating func values(of value: CIPA.DC.`008`.Value, at start: UInt32) {
        switch value {
        case .short(let values): append(values, length: value.shape.length)
        case .long(let values): append(values, length: value.shape.length)
        case .slong(let values): append(values, length: value.shape.length)
        case .rational(let values): append(values)
        case .srational(let values): append(values)

        case .byte(let values), .ascii(let values), .undefined(let values), .utf8(let values), .unknown(_, _, let values):
            bytes.append(contentsOf: values)

        case .directory: append(start)
        case .blocks(let blocks): for _ in blocks { append(start) }
        }
    }
}
