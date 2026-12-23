extension CIPA.DC.`008` {
    enum Role {
        case image
        case exif
        case leaf
    }
}

extension CIPA.DC.`008`.Role {
    static let blocks: [(offsets: CIPA.DC.`008`.Tag, lengths: CIPA.DC.`008`.Tag)] = [
        (.strips, .stripLengths), (.jpeg, .jpegLength),
    ]

    func child(at tag: CIPA.DC.`008`.Tag) -> Self? {
        switch (self, tag) {
        case (.image, .exif): .exif
        case (.image, .gps), (.exif, .interoperability): .leaf
        default: nil
        }
    }

    func lengths(of tag: CIPA.DC.`008`.Tag) -> CIPA.DC.`008`.Tag? {
        guard self == .image else { return nil }
        for pair in Self.blocks where pair.offsets == tag { return pair.lengths }
        return nil
    }

    static func points(_ tag: CIPA.DC.`008`.Tag) -> Bool {
        switch tag {
        case .exif, .gps, .interoperability, .strips, .tiles, .children, .jpeg: true
        default: false
        }
    }
}
