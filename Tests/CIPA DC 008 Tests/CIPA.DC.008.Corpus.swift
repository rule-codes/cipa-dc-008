import CIPA_DC_008
import Foundation
import Testing

enum Corpus {
    struct Picture: Sendable {
        let path: String
        let differences: [String]
        let reason: String?

        init(_ path: String) {
            (self.path, differences, reason) = (path, [], nil)
        }

        init(_ path: String, differs differences: [String], because reason: String) {
            (self.path, self.differences, self.reason) = (path, differences, reason)
        }
    }

    struct Metadata {
        let block: [Byte]
        let listing: String
    }

    static func metadata(of path: String) throws -> Metadata {
        var address = URL(filePath: #filePath)
        address.deleteLastPathComponent()
        address.deleteLastPathComponent()
        address.append(path: "Fixtures/Pictures/\(path).txt")
        let lines = try String(contentsOf: address, encoding: .utf8).split(whereSeparator: \.isNewline)
        let size = try #require(lines.first.flatMap { Int($0) })
        var block = [Byte](repeating: Byte(bitPattern: 0), count: size)
        for line in lines.dropFirst() where line.first != "[" {
            let parts = line.split(separator: " ")
            let start = try #require(parts.first.flatMap { Int($0) })
            let bytes = Fixture.hex(String(try #require(parts.last)))
            block.replaceSubrange(start..<start + bytes.count, with: bytes)
        }
        return Metadata(block: block, listing: lines.filter { $0.first == "[" }.joined(separator: "\n"))
    }

    static let pictures: [Picture] = [
        Picture("avif/Issue 649.avif"),
        Picture("cr2/Canon EOS 350D.CR2"),
        Picture("heic/IMG_1034.heic"),
        Picture("heic/IMG_2927.HEIC"),
        Picture("heic/IMG_2928.HEIC"),
        Picture("heic/IMG_2929.HEIC"),
        Picture("heic/Issue 263 dotnet.heic"),
        Picture("heic/Issue 487.heic"),
        Picture("heif/Sony ILCE-7M4 (A7M4).heif"),
        Picture("jpg/Android Depth Map.jpg"),
        Picture("jpg/Apple iPhone 4.jpg"),
        Picture("jpg/Blackberry Z10.jpg"),
        Picture("jpg/Bushnell Trophy HD Aggressor 119775C firmware BS685BWYx08237.jpg"),
        Picture(
            "jpg/Canon PowerShot S30 (2).jpg",
            differs: ["refused offset"],
            because: "The Interoperability pointer names byte 1368 of a block of 1352 bytes."
        ),
        Picture(
            "jpg/Canon PowerShot S330.jpg",
            differs: ["refused duplicate 0x0112"],
            because: "IFD0 holds Orientation twice."
        ),
        Picture("jpg/Casio EX-S1.jpg"),
        Picture("jpg/DJI Phantom 4 (1).jpg"),
        Picture("jpg/Epson PhotoPC 3000Z.jpg"),
        Picture(
            "jpg/FLIR.jpg",
            differs: [#"Exif SubIFD 0x9000 read "0220" listed """#, #"Exif SubIFD 0xa000 read "0100" listed """#],
            because: "The file writes both versions as ASCII, not UNDEFINED, and the listing shows nothing for them."
        ),
        Picture("jpg/FujiFilm DX-5.jpg"),
        Picture("jpg/Google Pixel 2.jpg"),
        Picture("jpg/HP PhotoSmart 735.jpg"),
        Picture("jpg/HTC Desire.jpg"),
        Picture("jpg/ImageTestSuite/1cbb1bb37d62c44f67374cd451643dc4.jpg"),
        Picture("jpg/ImageTestSuite/32d08f4a5eb10332506ebedbb9bc7257.jpg"),
        Picture("jpg/ImageTestSuite/40bb78b1ac031125a6d8466b374962a8.jpg"),
        Picture(
            "jpg/ImageTestSuite/8e5e74dbf9b68a322fbb9512db837329.jpg",
            differs: ["refused signature"],
            because: "The TIFF header does not hold 42; the listing reports an error too."
        ),
        Picture(
            "jpg/ImageTestSuite/c3018ebe53d0046eecb58858ca869a99.jpg",
            differs: ["refused signature"],
            because: "The TIFF header does not hold 42; the listing reports an error too."
        ),
        Picture("jpg/ImageTestSuite/fd44dc63fa7bdd12ee34fc602231ef02.jpg"),
        Picture("jpg/Issue 508.jpg"),
        Picture("jpg/JVC GR-DC2000.jpg"),
        Picture("jpg/Kodak DC210.jpg"),
        Picture(
            "jpg/Kodak ProBack.jpg",
            differs: ["refused cycle"],
            because: "The Interoperability pointer points back at IFD0."
        ),
        Picture("jpg/Konica Q-M100 (1).jpg"),
        Picture("jpg/Kyocera FC-S3.jpg"),
        Picture(
            "jpg/LG G3.jpg",
            differs: [
                "Exif Thumbnail 0x0103 only read", "Exif Thumbnail 0x0112 only read", "Exif Thumbnail 0x011a only read", "Exif Thumbnail 0x011b only read", "Exif Thumbnail 0x0128 only read",
                "Exif Thumbnail 0x0201 only read", "Exif Thumbnail 0x0202 only read",
            ],
            because: "IFD0 names an IFD1 that the reader reads; the listing has no thumbnail and states no error."
        ),
        Picture("jpg/Leica T (Typ 701).jpg"),
        Picture("jpg/Minolta DiMAGE X.jpg"),
        Picture("jpg/Motorola XT1068 (Moto G).jpg"),
        Picture("jpg/Multiple ICC segments.jpg"),
        Picture("jpg/Nexus 4.jpg"),
        Picture("jpg/Nikon E5000.jpg"),
        Picture("jpg/Nokia 3110c (Mobile Phone).jpg"),
        Picture("jpg/Noritsu Koki QSS.jpg"),
        Picture("jpg/Olympus C2040Z.jpg"),
        Picture("jpg/OnePlus8.jpg"),
        Picture("jpg/Oppo R7 Plus.jpg"),
        Picture(
            "jpg/Panasonic DMC-LC40.jpg",
            differs: ["refused duplicate 0x9286"],
            because: "A directory holds UserComment twice."
        ),
        Picture("jpg/Pentax Optio S4.jpg"),
        Picture("jpg/Photoshop (3).jpg"),
        Picture("jpg/Reconyx HF2 Pro Covert.jpg"),
        Picture("jpg/Ricoh DC-3Z (low res).jpg"),
        Picture("jpg/Samsung GT-I9000 (Galaxy S).jpg"),
        Picture("jpg/Sanyo SR662.jpg"),
        Picture("jpg/Seiko Epson PhotoPC 3000Z.jpg"),
        Picture("jpg/Sigma DP1.jpg"),
        Picture(
            "jpg/Sony DCR-PC110.jpg",
            differs: ["refused count"],
            because: "The thumbnail ends one byte past the block: 561 + 5995 in 6555 bytes."
        ),
        Picture("jpg/Sony DigitalMavica.jpg"),
        Picture("jpg/Traveler SX330Z.jpg"),
        Picture("jpg/Trust PowerCam Zoom LCD 710.JPG"),
        Picture("jpg/User Comment Encoding.jpg"),
        Picture("jpg/VTech Kidizoom camera.jpg"),
        Picture("jpg/metadata-extractor-dotnet issue 51.jpg"),
        Picture("png/Issue 280 (dotnet).png"),
        Picture("png/sampleWithExifData.png"),
        Picture("tif/GeoTIFF/ProjectedCSTypeGeoKey_2046_transverse_mercator_south_oriented.tif"),
        Picture("tif/GeoTIFF/ProjectedCSTypeGeoKey_27200_new_zealand_mapping_grid.tif"),
        Picture("tif/GeoTIFF/ProjectedCSTypeGeoKey_28191_cassini_soldner.tif"),
        Picture(
            "tif/ImageTestSuite/1af8e95246f4cfa4e5e58f67d6428ea3.tif",
            differs: ["refused overlap"],
            because: "An old-style JPEG TIFF: the JPEG stream of 4608 bytes holds the strip too, so the two blocks are more than the file."
        ),
        Picture(
            "tif/ImageTestSuite/m1-2743db7c68f091ddc61dcd582febff2d.tif",
            differs: ["refused count"],
            because: "A file damaged on purpose: a value runs past the end."
        ),
        Picture(
            "tif/ImageTestSuite/m1-76d5d8fd02d58b774f2bae6f7b763e3e.tif",
            differs: ["refused offset"],
            because: "A file damaged on purpose: an offset lies past the end."
        ),
        Picture(
            "tif/ImageTestSuite/m1-b127f0fb89daedea07abb50b9db2dfd9.tif",
            differs: ["refused duplicate 0x0103"],
            because: "A file damaged on purpose: Compression stands twice."
        ),
        Picture("tif/ImageTestSuite/m2-f0d7bcb90496c323c880a9773dfe93ff.tif"),
        Picture("tif/ImageTestSuite/m3-76d5d8fd02d58b774f2bae6f7b763e3e.tif"),
        Picture(
            "tif/ImageTestSuite/m3-f0d7bcb90496c323c880a9773dfe93ff.tif",
            differs: ["Exif IFD0 0x0214 only read"],
            because: "The field type of ReferenceBlackWhite is 45317; the reader keeps the entry as unknown, the listing drops it."
        ),
        Picture(
            "tif/ImageTestSuite/m7-f0d7bcb90496c323c880a9773dfe93ff.tif",
            differs: ["refused pointer 0x0111"],
            because: "A file damaged on purpose: the strip offsets and lengths do not pair."
        ),
        Picture(
            "tif/Issue 151.tif",
            differs: ["refused pointer 0x8769"],
            because: "The Exif pointer has field type 13 (IFD), which TIFF has and DC-008 does not; DC-008 gives the pointer as LONG."
        ),
        Picture("webp/HTC Desire.webp"),
        Picture("webp/Issue 473 (Java).webp"),
        Picture("webp/Nikon Coolpix P7000.webp"),
        Picture(
            "webp/Nikon D1X.webp",
            differs: ["refused duplicate 0x0000"],
            because: "The GPS directory holds tag 0 twice."
        ),
        Picture("webp/webpvp8x.webp"),
    ]
}
