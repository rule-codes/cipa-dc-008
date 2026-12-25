public import Binary
public import Byte

extension CIPA.DC.`008` {
    @frozen public struct Attributes: Hashable, Sendable {
        public var order: Binary.Endianness
        public var primary: Directory
        public var thumbnail: Directory?

        public init(order: Binary.Endianness = .big, primary: Directory = Directory(), thumbnail: Directory? = nil) {
            self.order = order
            self.primary = primary
            self.thumbnail = thumbnail
        }
    }
}

extension CIPA.DC.`008`.Attributes {
    public init(_ bytes: [Byte]) throws(CIPA.DC.`008`.Error) {
        let identifier = CIPA.DC.`008`.identifier
        let content = bytes.starts(with: identifier) ? Array(bytes.dropFirst(identifier.count)) : bytes
        var reader = try CIPA.DC.`008`.Reader(content)
        let (primary, end) = try reader.directory(at: reader.number(UInt32.self, at: 4), as: .image)
        guard end <= content.count - 4 else { throw .offset }
        let next = reader.number(UInt32.self, at: end)
        self.init(
            order: reader.order,
            primary: primary,
            thumbnail: next == 0 ? nil : try reader.directory(at: next, as: .image).directory
        )
    }

    public func serialize() throws(CIPA.DC.`008`.Error) -> [Byte] {
        let capacity = 8 + primary.length + (thumbnail?.length ?? 0)
        var writer = CIPA.DC.`008`.Writer(order, capacity: capacity)
        let next = try writer.directory(primary, as: .image).next
        if let thumbnail {
            writer.put(try writer.directory(thumbnail, as: .image).start, at: next)
        }
        return writer.bytes
    }
}

extension CIPA.DC.`008`.Attributes {
    public var exif: CIPA.DC.`008`.Directory? {
        get { directory(.exif) }
        set { primary[.exif] = newValue.map(CIPA.DC.`008`.Value.directory) }
    }

    public var gps: CIPA.DC.`008`.Directory? {
        get { directory(.gps) }
        set { primary[.gps] = newValue.map(CIPA.DC.`008`.Value.directory) }
    }

    private func directory(_ tag: CIPA.DC.`008`.Tag) -> CIPA.DC.`008`.Directory? {
        guard case .directory(let directory)? = primary[tag] else { return nil }
        return directory
    }

    mutating func set(_ value: CIPA.DC.`008`.Value?, at tag: CIPA.DC.`008`.Tag) {
        guard value != nil || exif != nil else { return }
        var directory = exif ?? .exif
        directory[tag] = value
        exif = directory
    }
}
