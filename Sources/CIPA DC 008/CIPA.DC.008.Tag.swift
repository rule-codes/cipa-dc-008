extension CIPA.DC.`008` {
    @frozen public struct Tag: RawRepresentable, Hashable, Sendable {
        public let rawValue: UInt16

        public init(rawValue: UInt16) {
            self.rawValue = rawValue
        }
    }
}

extension CIPA.DC.`008`.Tag {
    var code: UInt16 { rawValue }
}

extension CIPA.DC.`008`.Tag: Comparable {
    public static func < (left: Self, right: Self) -> Bool { left.rawValue < right.rawValue }
}

extension CIPA.DC.`008`.Tag {
    public static let width = Self(rawValue: 0x0100)
    public static let height = Self(rawValue: 0x0101)
    public static let strips = Self(rawValue: 0x0111)
    public static let orientation = Self(rawValue: 0x0112)
    public static let stripLengths = Self(rawValue: 0x0117)
    public static let modified = Self(rawValue: 0x0132)
    public static let tiles = Self(rawValue: 0x0144)
    public static let children = Self(rawValue: 0x014A)
    public static let jpeg = Self(rawValue: 0x0201)
    public static let jpegLength = Self(rawValue: 0x0202)
    public static let exif = Self(rawValue: 0x8769)
    public static let gps = Self(rawValue: 0x8825)
    public static let interoperability = Self(rawValue: 0xA005)
    public static let version = Self(rawValue: 0x9000)
    public static let original = Self(rawValue: 0x9003)
    public static let digitized = Self(rawValue: 0x9004)
    public static let modifiedZone = Self(rawValue: 0x9010)
    public static let originalZone = Self(rawValue: 0x9011)
    public static let digitizedZone = Self(rawValue: 0x9012)
    public static let maker = Self(rawValue: 0x927C)
    public static let modifiedFraction = Self(rawValue: 0x9290)
    public static let originalFraction = Self(rawValue: 0x9291)
    public static let digitizedFraction = Self(rawValue: 0x9292)
    public static let pixelWidth = Self(rawValue: 0xA002)
    public static let pixelHeight = Self(rawValue: 0xA003)
}

extension CIPA.DC.`008`.Tag {
    public static let gpsVersion = Self(rawValue: 0x0000)
    public static let latitudeReference = Self(rawValue: 0x0001)
    public static let latitude = Self(rawValue: 0x0002)
    public static let longitudeReference = Self(rawValue: 0x0003)
    public static let longitude = Self(rawValue: 0x0004)
    public static let altitudeReference = Self(rawValue: 0x0005)
    public static let altitude = Self(rawValue: 0x0006)
}
