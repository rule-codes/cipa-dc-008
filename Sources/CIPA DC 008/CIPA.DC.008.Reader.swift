internal import Binary
internal import Byte

extension CIPA.DC.`008` {
    struct Reader {
        let bytes: [Byte]
        let order: Binary.Endianness
        var visited: [Int] = []
        var claimed = 0

        init(_ bytes: [Byte]) throws(Error) {
            guard bytes.count >= 8 else { throw .signature }
            switch (bytes[0].bitPattern, bytes[1].bitPattern) {
            case (0x49, 0x49): self.order = .little
            case (0x4D, 0x4D): self.order = .big
            default: throw .signature
            }
            self.bytes = bytes
            guard number(UInt16.self, at: 2) == 42 else { throw .signature }
        }
    }
}

extension CIPA.DC.`008`.Reader {
    func number<Number: FixedWidthInteger>(_ type: Number.Type, at offset: Int) -> Number {
        guard let number = Number(bytes: bytes[offset..<(offset + Number.bitWidth / 8)], endianness: order) else {
            preconditionFailure()
        }
        return number
    }

    func numbers<Number: FixedWidthInteger>(_ type: Number.Type, in range: Range<Int>) -> [Number] {
        stride(from: range.lowerBound, to: range.upperBound, by: Number.bitWidth / 8).map { number(type, at: $0) }
    }

    func rationals<Number: FixedWidthInteger & Sendable>(
        _ type: Number.Type,
        in range: Range<Int>
    ) -> [CIPA.DC.`008`.Rational<Number>] {
        stride(from: range.lowerBound, to: range.upperBound, by: 8).map { offset in
            CIPA.DC.`008`.Rational(number(type, at: offset), number(type, at: offset + 4))
        }
    }

    mutating func range(at offset: UInt32, count: UInt32, width: Int) throws(CIPA.DC.`008`.Error) -> Range<Int> {
        guard let start = Int(exactly: offset), start <= bytes.count else { throw .offset }
        guard let count = Int(exactly: count), count <= (bytes.count - start) / width else { throw .count }
        guard count * width <= bytes.count - claimed else { throw .overlap }
        claimed += count * width
        return start..<(start + count * width)
    }

    mutating func value(at field: Int) throws(CIPA.DC.`008`.Error) -> CIPA.DC.`008`.Value {
        let code = number(UInt16.self, at: field + 2)
        let count = number(UInt32.self, at: field + 4)
        guard let kind = CIPA.DC.`008`.Kind(rawValue: code) else {
            return .unknown(kind: code, count: count, field: Array(bytes[(field + 8)..<(field + 12)]))
        }
        let range =
            count <= UInt32(4 / kind.width)
            ? (field + 8)..<(field + 8 + Int(count) * kind.width)
            : try range(at: number(UInt32.self, at: field + 8), count: count, width: kind.width)
        return switch kind {
        case .byte: .byte(Array(bytes[range]))
        case .ascii: .ascii(Array(bytes[range]))
        case .short: .short(numbers(UInt16.self, in: range))
        case .long: .long(numbers(UInt32.self, in: range))
        case .rational: .rational(rationals(UInt32.self, in: range))
        case .undefined: .undefined(Array(bytes[range]))
        case .slong: .slong(numbers(Int32.self, in: range))
        case .srational: .srational(rationals(Int32.self, in: range))
        case .utf8: .utf8(Array(bytes[range]))
        }
    }

    mutating func directory(
        at offset: UInt32,
        as role: CIPA.DC.`008`.Role
    ) throws(CIPA.DC.`008`.Error) -> (directory: CIPA.DC.`008`.Directory, end: Int) {
        guard let start = Int(exactly: offset), start >= 8, start <= bytes.count - 2 else { throw .offset }
        guard !visited.contains(start) else { throw .cycle }
        visited.append(start)
        let count = Int(number(UInt16.self, at: start))
        guard count <= (bytes.count - start - 2) / 12 else { throw .count }
        let end = start + 2 + count * 12
        var entries: [CIPA.DC.`008`.Entry] = []
        entries.reserveCapacity(count)
        for field in stride(from: start + 2, to: end, by: 12) {
            let tag = CIPA.DC.`008`.Tag(rawValue: number(UInt16.self, at: field))
            var value = try value(at: field)
            if let child = role.child(at: tag) {
                guard case .long(let offsets) = value, offsets.count == 1 else { throw .pointer(tag) }
                value = .directory(try directory(at: offsets[0], as: child).directory)
            }
            entries.append(CIPA.DC.`008`.Entry(tag, value))
        }
        var directory = try CIPA.DC.`008`.Directory(entries)
        if role == .image { try blocks(of: &directory) }
        return (directory, end)
    }

    mutating func blocks(of directory: inout CIPA.DC.`008`.Directory) throws(CIPA.DC.`008`.Error) {
        for pair in CIPA.DC.`008`.Role.blocks {
            guard let value = directory[pair.offsets] else { continue }
            guard let offsets = value.numbers, let lengths = directory[pair.lengths]?.numbers,
                offsets.count == lengths.count
            else { throw .pointer(pair.offsets) }
            var blocks: [[Byte]] = []
            blocks.reserveCapacity(offsets.count)
            for (offset, length) in zip(offsets, lengths) {
                blocks.append(Array(bytes[try range(at: offset, count: length, width: 1)]))
            }
            directory[pair.offsets] = .blocks(blocks)
            directory[pair.lengths] = nil
        }
    }
}
