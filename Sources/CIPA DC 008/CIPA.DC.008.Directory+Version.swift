internal import Byte

extension CIPA.DC.`008`.Directory {
    static var exif: Self {
        var directory = Self()
        directory[.version] = .undefined([Byte](utf8: "0300"))
        return directory
    }

    static var gps: Self {
        var directory = Self()
        directory[.gpsVersion] = .byte([2, 4, 0, 0].map(Byte.init(bitPattern:)))
        return directory
    }
}
