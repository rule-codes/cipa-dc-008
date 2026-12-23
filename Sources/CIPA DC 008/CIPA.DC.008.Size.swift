extension CIPA.DC.`008` {
    @frozen public struct Size: Hashable, Sendable {
        public var width: UInt32
        public var height: UInt32

        public init(width: UInt32, height: UInt32) {
            self.width = width
            self.height = height
        }
    }
}

extension CIPA.DC.`008`.Attributes {
    public var size: CIPA.DC.`008`.Size? {
        get {
            guard let exif, let width = exif[.pixelWidth]?.number, let height = exif[.pixelHeight]?.number else {
                return nil
            }
            return CIPA.DC.`008`.Size(width: width, height: height)
        }
        set {
            set(newValue.map { .long([$0.width]) }, at: .pixelWidth)
            set(newValue.map { .long([$0.height]) }, at: .pixelHeight)
        }
    }
}
