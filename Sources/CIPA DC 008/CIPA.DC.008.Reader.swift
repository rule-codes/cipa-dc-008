internal import Binary
internal import Byte

extension CIPA.DC.`008` {
    struct Reader {
        let bytes: [Byte]
        let order: Binary.Endianness
        private var visited: [UInt32] = []
        private var unclaimed: UInt64

        init(_ bytes: [Byte]) throws(Error) {
            guard bytes.count >= 8 else { throw .signature }
            switch (bytes[0].bitPattern, bytes[1].bitPattern) {
            case (0x49, 0x49): self.order = .little
            case (0x4D, 0x4D): self.order = .big
            default: throw .signature
            }
            self.bytes = bytes
            self.unclaimed = UInt64(bytes.count)
            guard try number(UInt16.self, after: 2) == 42 else { throw .signature }
        }
    }
}

extension CIPA.DC.`008`.Reader {
    func number<Number: FixedWidthInteger>(
        _ type: Number.Type,
        _ offset: UInt32 = 0,
        after base: UInt32
    ) throws(CIPA.DC.`008`.Error) -> Number {
        try number(type, at: UInt64(base) + UInt64(offset))
    }

    private func number<Number: FixedWidthInteger>(
        _ type: Number.Type,
        at start: UInt64
    ) throws(CIPA.DC.`008`.Error) -> Number {
        let span = bytes.span
        guard start <= span.count,
            let number = Number(
                span.extracting(Int(start)...).extracting(first: MemoryLayout<Number>.size),
                endianness: order
            )
        else { throw .offset }
        return number
    }

    private func range(
        _ length: UInt64,
        _ offset: UInt32 = 0,
        after base: UInt32
    ) throws(CIPA.DC.`008`.Error) -> Range<Int> {
        let start = UInt64(base) + UInt64(offset)
        guard start <= bytes.count else { throw .offset }
        guard length <= bytes.count - Int(start) else { throw .count }
        return Int(start)..<(Int(start) + Int(length))
    }

    private func block(
        _ length: UInt64,
        _ offset: UInt32 = 0,
        after base: UInt32
    ) throws(CIPA.DC.`008`.Error) -> [Byte] {
        Array(bytes[try range(length, offset, after: base)])
    }

    private func numbers<Number: FixedWidthInteger>(
        _ type: Number.Type,
        _ count: UInt32,
        width: UInt8,
        _ offset: UInt32,
        after base: UInt32
    ) throws(CIPA.DC.`008`.Error) -> [Number] {
        let start = UInt64(base) + UInt64(offset)
        var numbers: [Number] = []
        numbers.reserveCapacity(Int(clamping: count))
        for index in 0..<count {
            numbers.append(try number(type, at: start + UInt64(index) * UInt64(width)))
        }
        return numbers
    }

    private func rationals<Number: FixedWidthInteger & Sendable>(
        _ type: Number.Type,
        _ count: UInt32,
        after base: UInt32
    ) throws(CIPA.DC.`008`.Error) -> [CIPA.DC.`008`.Rational<Number>] {
        var rationals: [CIPA.DC.`008`.Rational<Number>] = []
        rationals.reserveCapacity(Int(clamping: count))
        for index in 0..<count {
            let start = UInt64(base) + UInt64(index) * 8
            rationals.append(CIPA.DC.`008`.Rational(try number(type, at: start), try number(type, at: start + 4)))
        }
        return rationals
    }

    private mutating func claim(_ length: UInt64) throws(CIPA.DC.`008`.Error) {
        guard length <= unclaimed else { throw .overlap }
        unclaimed -= length
    }

    private mutating func value(
        _ field: UInt32,
        after table: UInt32
    ) throws(CIPA.DC.`008`.Error) -> CIPA.DC.`008`.Value {
        let code = try number(UInt16.self, field + 2, after: table)
        let count = try number(UInt32.self, field + 4, after: table)
        guard let kind = CIPA.DC.`008`.Kind(rawValue: code) else {
            return .unknown(kind: code, count: count, field: try block(4, field + 8, after: table))
        }
        let length = UInt64(count) * UInt64(kind.width)
        var (offset, base) = (field + 8, table)
        if length > 4 {
            (offset, base) = (0, try number(UInt32.self, offset, after: base))
            _ = try range(length, after: base)
            try claim(length)
        }
        return switch kind {
        case .byte: .byte(try block(length, offset, after: base))
        case .ascii: .ascii(try block(length, offset, after: base))
        case .short: .short(try numbers(UInt16.self, count, width: kind.width, offset, after: base))
        case .long: .long(try numbers(UInt32.self, count, width: kind.width, offset, after: base))
        case .rational: .rational(try rationals(UInt32.self, count, after: base))
        case .undefined: .undefined(try block(length, offset, after: base))
        case .slong: .slong(try numbers(Int32.self, count, width: kind.width, offset, after: base))
        case .srational: .srational(try rationals(Int32.self, count, after: base))
        case .utf8: .utf8(try block(length, offset, after: base))
        }
    }

    mutating func directory(
        at offset: UInt32,
        as role: CIPA.DC.`008`.Role
    ) throws(CIPA.DC.`008`.Error) -> (directory: CIPA.DC.`008`.Directory, end: UInt32) {
        guard offset >= 8 else { throw .offset }
        guard !visited.contains(offset) else { throw .cycle }
        visited.append(offset)
        let count = try number(UInt16.self, after: offset)
        _ = try range(UInt64(count) * 12, 2, after: offset)
        var entries: [CIPA.DC.`008`.Entry] = []
        entries.reserveCapacity(Int(count))
        for index in 0..<count {
            let field = 2 + UInt32(index) * 12
            let tag = CIPA.DC.`008`.Tag(rawValue: try number(UInt16.self, field, after: offset))
            var value = try value(field, after: offset)
            if let child = role.child(at: tag) {
                guard case .long(let offsets) = value, offsets.count == 1 else { throw .pointer(tag) }
                value = .directory(try directory(at: offsets[0], as: child).directory)
            }
            entries.append(CIPA.DC.`008`.Entry(tag, value))
        }
        var directory = try CIPA.DC.`008`.Directory(entries)
        if role == .image { try blocks(of: &directory) }
        return (directory, 2 + UInt32(count) * 12)
    }

    private mutating func blocks(of directory: inout CIPA.DC.`008`.Directory) throws(CIPA.DC.`008`.Error) {
        for pair in CIPA.DC.`008`.Role.blocks {
            guard let value = directory[pair.offsets] else { continue }
            guard let offsets = value.numbers, let lengths = directory[pair.lengths]?.numbers,
                offsets.count == lengths.count
            else { throw .pointer(pair.offsets) }
            var blocks: [[Byte]] = []
            blocks.reserveCapacity(offsets.count)
            for (offset, length) in zip(offsets, lengths) {
                blocks.append(try block(UInt64(length), after: offset))
                try claim(UInt64(length))
            }
            directory[pair.offsets] = .blocks(blocks)
            directory[pair.lengths] = nil
        }
    }
}
