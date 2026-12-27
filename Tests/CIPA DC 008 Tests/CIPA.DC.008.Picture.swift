import CIPA_DC_008

enum Picture {
    static func exif(_ file: [UInt8]) -> [UInt8]? {
        if starts(file, at: 0, [0xFF, 0xD8]) { return jpeg(file) }
        if starts(file, at: 0, [0x89, 0x50, 0x4E, 0x47]) { return png(file) }
        if starts(file, at: 0, Array("RIFF".utf8)) && starts(file, at: 8, Array("WEBP".utf8)) { return webp(file) }
        if tiff(file, at: 0) { return file }
        return embedded(file)
    }

    private static func starts(_ file: [UInt8], at index: Int, _ part: [UInt8]) -> Bool {
        index <= file.count - part.count && file[index..<index + part.count].elementsEqual(part)
    }

    private static func tiff(_ file: [UInt8], at index: Int) -> Bool {
        starts(file, at: index, [0x49, 0x49, 0x2A, 0x00]) || starts(file, at: index, [0x4D, 0x4D, 0x00, 0x2A])
    }

    private static let identifier: [UInt8] = Array("Exif".utf8) + [0, 0]

    private static func jpeg(_ file: [UInt8]) -> [UInt8]? {
        var index = 2
        while index + 4 <= file.count, file[index] == 0xFF {
            let marker = file[index + 1]
            if marker == 0xFF {
                index += 1
                continue
            }
            if marker == 0xDA || marker == 0xD9 { return nil }
            let length = Int(file[index + 2]) << 8 | Int(file[index + 3])
            let end = min(index + 2 + max(length, 2), file.count)
            if marker == 0xE1, starts(file, at: index + 4, identifier) { return Array(file[index + 4..<end]) }
            index = end
        }
        return nil
    }

    private static func png(_ file: [UInt8]) -> [UInt8]? {
        var index = 8
        while index + 8 <= file.count {
            let length = file[index..<index + 4].reduce(0) { $0 << 8 | Int($1) }
            let start = index + 8
            guard length <= file.count - start else { return nil }
            if starts(file, at: index + 4, Array("eXIf".utf8)) { return Array(file[start..<start + length]) }
            index = start + length + 4
        }
        return nil
    }

    private static func webp(_ file: [UInt8]) -> [UInt8]? {
        var index = 12
        while index + 8 <= file.count {
            let length = file[index + 4..<index + 8].reversed().reduce(0) { $0 << 8 | Int($1) }
            let start = index + 8
            guard length <= file.count - start else { return nil }
            if starts(file, at: index, Array("EXIF".utf8)) { return Array(file[start..<start + length]) }
            index = start + length + length % 2
        }
        return nil
    }

    private static func embedded(_ file: [UInt8]) -> [UInt8]? {
        var index = 0
        while index + 10 <= file.count {
            if file[index] == identifier[0], starts(file, at: index, identifier), tiff(file, at: index + 6) {
                return Array(file[index...])
            }
            index += 1
        }
        return nil
    }
}
