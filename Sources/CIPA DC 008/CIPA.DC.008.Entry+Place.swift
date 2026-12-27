internal import Byte

extension CIPA.DC.`008`.Entry {
    typealias Place = (start: UInt32, end: UInt32)

    static func place(_ length: Int, after end: UInt32) throws(CIPA.DC.`008`.Error) -> Place {
        let start = UInt64(end) + UInt64(end % 2)
        guard let length = UInt32(exactly: length), let end = UInt32(exactly: start + UInt64(length)) else {
            throw .size
        }
        return (UInt32(truncatingIfNeeded: start), end)
    }

    func place(after end: UInt32, as role: CIPA.DC.`008`.Role) throws(CIPA.DC.`008`.Error) -> Place {
        switch value {
        case .directory(let directory):
            guard let child = role.child(at: tag) else { throw .pointer(tag) }
            return try directory.place(after: end, as: child)

        case .blocks(let blocks):
            guard role.lengths(of: tag) != nil else { throw .pointer(tag) }
            var place = (start: UInt32(0), end: end)
            for block in blocks { place = try Self.place(block.count, after: place.end) }
            return blocks.count > 1 ? try Self.place(value.shape.length, after: place.end) : place

        case .unknown: throw .kind(tag)
        case _ where CIPA.DC.`008`.Role.points(tag): throw .pointer(tag)

        default:
            let length = value.shape.length
            return length > 4 ? try Self.place(length, after: end) : (0, end)
        }
    }
}

extension CIPA.DC.`008`.Directory {
    func table(after end: UInt32) throws(CIPA.DC.`008`.Error) -> CIPA.DC.`008`.Entry.Place {
        guard let count = UInt16(exactly: entries.count) else { throw .size }
        return try CIPA.DC.`008`.Entry.place(6 + Int(count) * 12, after: end)
    }

    func place(
        after end: UInt32,
        as role: CIPA.DC.`008`.Role
    ) throws(CIPA.DC.`008`.Error) -> CIPA.DC.`008`.Entry.Place {
        var place = try table(after: end)
        for entry in entries { place.end = try entry.place(after: place.end, as: role).end }
        return place
    }

    func measured() throws(CIPA.DC.`008`.Error) -> Self {
        var measured = self
        for entry in entries {
            guard case .blocks(let blocks) = entry.value else { continue }
            guard let tag = CIPA.DC.`008`.Role.image.lengths(of: entry.tag), self[tag] == nil else {
                throw .pointer(entry.tag)
            }
            measured[tag] = .long(blocks.map { UInt32(truncatingIfNeeded: $0.count) })
        }
        return measured
    }
}

extension CIPA.DC.`008`.Value {
    var shape: (kind: UInt16, count: Int, length: Int) {
        switch self {
        case .byte(let values): (CIPA.DC.`008`.Kind.byte.code, values.count, values.count)
        case .ascii(let values): (CIPA.DC.`008`.Kind.ascii.code, values.count, values.count)
        case .undefined(let values): (CIPA.DC.`008`.Kind.undefined.code, values.count, values.count)
        case .utf8(let values): (CIPA.DC.`008`.Kind.utf8.code, values.count, values.count)
        case .short(let values): (CIPA.DC.`008`.Kind.short.code, values.count, values.count * 2)
        case .long(let values): (CIPA.DC.`008`.Kind.long.code, values.count, values.count * 4)
        case .slong(let values): (CIPA.DC.`008`.Kind.slong.code, values.count, values.count * 4)
        case .rational(let values): (CIPA.DC.`008`.Kind.rational.code, values.count, values.count * 8)
        case .srational(let values): (CIPA.DC.`008`.Kind.srational.code, values.count, values.count * 8)
        case .blocks(let blocks): (CIPA.DC.`008`.Kind.long.code, blocks.count, blocks.count * 4)
        case .directory: (CIPA.DC.`008`.Kind.long.code, 1, 4)
        case .unknown(let kind, _, let field): (kind, field.count, field.count)
        }
    }
}
