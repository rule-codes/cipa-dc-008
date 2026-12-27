import CIPA_DC_008
import Testing

@Suite
struct `CIPA.DC.008.Attributes Tests` {
    typealias Attributes = CIPA.DC.`008`.Attributes
    typealias Directory = CIPA.DC.`008`.Directory
    typealias Entry = CIPA.DC.`008`.Entry
    typealias Error = CIPA.DC.`008`.Error
    typealias Tag = CIPA.DC.`008`.Tag

    @Test(arguments: [Binary.Endianness.little, .big])
    func `A block that another program wrote is read in both byte orders`(order: Binary.Endianness) throws {
        let attributes = try Attributes(Fixture.hex(order == .little ? Fixture.little : Fixture.big))
        #expect(attributes.order == order)
        #expect(attributes.primary[Tag(rawValue: 0x010F)]?.text == "Maker")
        #expect(attributes.orientation == .rightTop)
        #expect(attributes.size == CIPA.DC.`008`.Size(width: 4000, height: 3000))
        #expect(attributes.gps?.entries.count == 6)
        #expect(attributes.thumbnail == nil)
        #expect(attributes[.modified]?.moment == (try Calendar.Gregorian.Moment(year: 2024, month: 5, day: 6, hour: 7, minute: 8, second: 9)))
        let original = try #require(attributes[.original])
        #expect(original.moment == (try Calendar.Gregorian.Moment(year: 2023, month: 1, day: 2, hour: 3, minute: 4, second: 5, millisecond: 250)))
        #expect(original.zone == .seconds(3600))
        let position = try #require(attributes.position)
        #expect(abs(position.latitude.underlying - 52.370_094_444) < 1e-8)
        #expect(abs(position.longitude.underlying + 4.891_666_667) < 1e-8)
        #expect(position.altitude == -2.5)
    }

    @Test(arguments: [Binary.Endianness.little, .big])
    func `Every kind of value is the same after writing and reading`(order: Binary.Endianness) throws {
        let bytes = [1, 2, 3, 4, 5].map(Byte.init(bitPattern:))
        let values: [CIPA.DC.`008`.Value] = [
            .byte(bytes), .byte([]), .ascii(bytes), .undefined(bytes), .undefined(Array(bytes.prefix(3))), .utf8(bytes),
            .short([1, 0xFFFE]), .short([1, 2, 3]), .long([0xFFFF_FFFE]), .long([1, 2]),
            .rational([CIPA.DC.`008`.Rational(10, 1000), CIPA.DC.`008`.Rational(0, 0)]), .slong([.min]), .slong([-1, 1]),
            .srational([CIPA.DC.`008`.Rational(-1, 3)]),
        ]
        let entries = values.enumerated().map { Entry(Tag(rawValue: UInt16($0.offset) + 0xC000), $0.element) }
        let attributes = Attributes(order: order, primary: try Directory(entries))
        let written = try attributes.serialize()
        #expect(try Attributes(written) == attributes)
        #expect(try Attributes(CIPA.DC.`008`.identifier + written) == attributes)
    }

    @Test
    func `The bytes of a small file are known`() throws {
        var attributes = Attributes(order: .little)
        attributes.orientation = .leftBottom
        attributes.primary[Tag(rawValue: 0x010F)] = .text("Maker")
        #expect(
            try attributes.serialize()
                == Fixture.file(
                    .little,
                    [(0x010F, 2, 6, Fixture.long(38)), (0x0112, 3, 1, Fixture.long(8))],
                    tail: [Byte](utf8: "Maker\0")
                )
        )
    }

    @Test
    func `Thumbnails, strips and the interoperability directory survive a new layout`() throws {
        let jpeg = Fixture.hex("ffd8010203ffd9")
        let interoperability = try Directory([Entry(Tag(rawValue: 1), .text("R98"))])
        let attributes = Attributes(
            order: .big,
            primary: try Directory([
                Entry(.strips, .blocks([jpeg, [], Array(jpeg.prefix(3))])),
                Entry(.exif, .directory(try Directory([Entry(.interoperability, .directory(interoperability))]))),
            ]),
            thumbnail: try Directory([Entry(.jpeg, .blocks([jpeg]))])
        )
        #expect(try Attributes(attributes.serialize()) == attributes)
    }

    @Test
    func `A removed directory leaves no byte behind and every other tag stays`() throws {
        let bytes = Fixture.hex(Fixture.little)
        let latitude = Fixture.hex("3400000001000000160000000100000069020000")
        var attributes = try Attributes(bytes)
        #expect(Fixture.contains(bytes, latitude))
        attributes.gps = nil
        let written = try attributes.serialize()
        #expect(!Fixture.contains(written, latitude))
        let read = try Attributes(written)
        #expect(read == attributes)
        #expect(read.gps == nil)
        #expect(read.position == nil)
        #expect(read.exif == (try Attributes(bytes)).exif)
        attributes.exif = nil
        #expect(attributes.exif == nil)
        #expect(attributes.primary.entries.count == 3)
    }

    @Test
    func `A file with another start is refused`() {
        for text in ["", "49492a00", "4a4a2a0008000000", "49492b0008000000", "49494d4d08000000"] {
            #expect(throws: Error.signature) { try Attributes(Fixture.hex(text)) }
        }
    }

    @Test
    func `Every shorter start of a file is refused`() {
        let bytes = Fixture.hex(Fixture.little)
        for count in 0..<(bytes.count - 8) {
            #expect(throws: Error.self) { try Attributes(Array(bytes.prefix(count))) }
        }
    }

    @Test
    func `A file with any one byte changed is refused or read and written the same`() throws {
        for text in [Fixture.little, Fixture.big] {
            let bytes = Array(Fixture.hex(text).dropFirst(6))
            for index in bytes.indices {
                for pattern in [0x00, 0x01, 0x7F, 0xFF] as [UInt8] {
                    var changed = bytes
                    changed[index] = Byte(bitPattern: pattern)
                    let attributes: Attributes
                    let written: [Byte]
                    do throws(Error) {
                        attributes = try Attributes(changed)
                        written = try attributes.serialize()
                    } catch { continue }
                    #expect(try Attributes(written) == attributes)
                }
            }
        }
    }

    @Test
    func `An offset outside the data is refused`() {
        let far = Fixture.long(0xFFFF_FFFF)
        #expect(throws: Error.offset) { try Attributes(Fixture.file(.little, [(0x010F, 2, 9, far)])) }
        #expect(throws: Error.offset) { try Attributes(Fixture.file(.little, [(0x8769, 4, 1, far)])) }
        #expect(throws: Error.offset) { try Attributes(Fixture.file(.little, [(0x8769, 4, 1, Fixture.long(2))])) }
        #expect(throws: Error.offset) { try Attributes(Fixture.file(.little, [], next: 0xFFFF_FFFF)) }
        #expect(throws: Error.offset) {
            try Attributes(Fixture.file(.little, [(0x0201, 4, 1, far), (0x0202, 4, 1, Fixture.long(1))]))
        }
    }

    @Test
    func `A count that runs past the data or overflows is refused`() {
        for (kind, count) in [(2, 0xFFFF_FFFF), (5, 0xFFFF_FFFF), (5, 0x2000_0001), (4, 0x4000_0001), (2, 19)] as [(UInt32, UInt32)] {
            #expect(throws: Error.count) { try Attributes(Fixture.file(.little, [(0x010F, kind, count, Fixture.long(8))])) }
        }
        #expect(throws: Error.count) { try Attributes(Fixture.hex("49492a0008000000ffff00000000")) }
    }

    @Test
    func `A directory that points to itself or to one already read is refused`() {
        let start = Fixture.long(8)
        #expect(throws: Error.cycle) { try Attributes(Fixture.file(.little, [], next: 8)) }
        #expect(throws: Error.cycle) { try Attributes(Fixture.file(.little, [(0x8769, 4, 1, start)])) }
        #expect(throws: Error.cycle) { try Attributes(Fixture.file(.little, [(0x8825, 4, 1, start)])) }
        #expect(throws: Error.cycle) {
            try Attributes(
                Fixture.file(
                    .little,
                    [(0x8769, 4, 1, Fixture.long(38)), (0x8825, 4, 1, Fixture.long(38))],
                    tail: Fixture.hex("000000000000")
                )
            )
        }
    }

    @Test
    func `Values that together claim more than the file holds are refused`() {
        let fields = (0..<4).map { (tag: UInt32(0xC000 + $0), kind: UInt32(1), count: UInt32(40), field: Fixture.long(0)) }
        #expect(throws: Error.overlap) { try Attributes(Fixture.file(.little, fields)) }
    }

    @Test
    func `A tag that stands twice and a pointer of another kind are refused`() {
        let short = (tag: UInt32(0x0112), kind: UInt32(3), count: UInt32(1), field: Fixture.long(1))
        #expect(throws: Error.duplicate(.orientation)) { try Attributes(Fixture.file(.little, [short, short])) }
        #expect(throws: Error.pointer(.exif)) {
            try Attributes(Fixture.file(.little, [(0x8769, 3, 1, Fixture.long(8))]))
        }
        #expect(throws: Error.pointer(.jpeg)) {
            try Attributes(Fixture.file(.little, [(0x0201, 4, 1, Fixture.long(8))]))
        }
    }

    @Test
    func `A value of an unknown kind is read and not written`() throws {
        var attributes = try Attributes(
            Fixture.file(.little, [(0x0112, 3, 1, Fixture.long(3)), (0xC000, 99, 7, Fixture.long(5))])
        )
        let tag = Tag(rawValue: 0xC000)
        #expect(attributes.orientation == .bottomRight)
        #expect(attributes.primary[tag] == .unknown(kind: 99, count: 7, field: Fixture.long(5)))
        #expect(throws: Error.kind(tag)) { try attributes.serialize() }
        attributes.primary[tag] = nil
        #expect(try Attributes(attributes.serialize()) == attributes)
    }

    @Test
    func `A pointer that would point nowhere is not written`() throws {
        let nested = CIPA.DC.`008`.Value.directory(Directory())
        let cases: [(Tag, CIPA.DC.`008`.Value)] = [
            (.children, .long([8])), (.tiles, .long([8])), (.gps, .long([8])), (.orientation, nested),
            (.interoperability, nested), (.orientation, .blocks([])),
        ]
        for (tag, value) in cases {
            let attributes = Attributes(primary: try Directory([Entry(tag, value)]))
            #expect(throws: Error.pointer(tag)) { try attributes.serialize() }
        }
        let twice = try Directory([Entry(.jpeg, .blocks([[]])), Entry(.jpegLength, .long([0]))])
        #expect(throws: Error.pointer(.jpeg)) { try Attributes(primary: twice).serialize() }
    }

    @Test
    func `A directory of more entries than a file can count is not written`() throws {
        let entries = (0...UInt16.max).map { Entry(Tag(rawValue: $0), .byte([])) }
        #expect(throws: Error.size) { try Attributes(primary: Directory(entries)).serialize() }
    }

    @Test
    func `Each kind of value has its own bytes`() throws {
        let bytes = [Byte](utf8: "hello")
        let kinds: [(value: CIPA.DC.`008`.Value, kind: UInt32, count: UInt32, data: [Byte])] = [
            (.byte(bytes), 1, 5, bytes), (.ascii(bytes), 2, 5, bytes), (.undefined(bytes), 7, 5, bytes), (.utf8(bytes), 129, 5, bytes),
            (.short([1, 2, 0xFFFE]), 3, 3, Fixture.hex("01000200feff")),
            (.long([1, 0xFFFF_FFFE]), 4, 2, Fixture.hex("01000000feffffff")),
            (.slong([-2, 1]), 9, 2, Fixture.hex("feffffff01000000")),
            (.rational([CIPA.DC.`008`.Rational(1, 2)]), 5, 1, Fixture.hex("0100000002000000")),
            (.srational([CIPA.DC.`008`.Rational(-1, 2)]), 10, 1, Fixture.hex("ffffffff02000000")),
        ]
        for (value, kind, count, data) in kinds {
            let file = Fixture.file(.little, [(0xC000, kind, count, Fixture.long(26))], tail: data)
            let attributes = Attributes(order: .little, primary: try Directory([Entry(Tag(rawValue: 0xC000), value)]))
            #expect(try attributes.serialize() == file)
            #expect(try Attributes(file) == attributes)
        }
    }

    @Test
    func `Blocks and a thumbnail have known places`() throws {
        let first = Fixture.hex("010203")
        let second = Fixture.hex("0405")
        let attributes = Attributes(
            order: .little,
            primary: try Directory([Entry(.strips, .blocks([first, second]))]),
            thumbnail: try Directory([Entry(.jpeg, .blocks([second]))])
        )
        let primary = Fixture.file(
            .little,
            [(0x0111, 4, 2, Fixture.long(44)), (0x0117, 4, 2, Fixture.long(52))],
            next: 60,
            tail: Fixture.hex("010203000405") + Fixture.long(38) + Fixture.long(42) + Fixture.long(3) + Fixture.long(2)
        )
        let thumbnail = Fixture.file(
            .little,
            [(0x0201, 4, 1, Fixture.long(90)), (0x0202, 4, 1, Fixture.long(2))],
            tail: second
        )
        #expect(try attributes.serialize() == primary + thumbnail.dropFirst(8))
    }

    @Test
    func `A file that would need more than 4 GiB is refused`() throws {
        let block = [Byte](repeating: Byte(bitPattern: 1), count: 1 << 20)
        for count in [4096, 1 << 20] {
            let image = try Directory([Entry(.strips, .blocks(Array(repeating: block, count: count)))])
            #expect(throws: Error.size) { try Attributes(primary: image).serialize() }
            #expect(throws: Error.size) { try Attributes(thumbnail: image).serialize() }
        }
    }

    @Test
    func `Blocks outside an image are not written`() throws {
        for tag in [Tag.strips, .orientation] {
            let nested = try Directory([Entry(tag, .blocks([[]]))])
            #expect(throws: Error.pointer(tag)) {
                try Attributes(primary: Directory([Entry(.exif, .directory(nested))])).serialize()
            }
        }
    }

    @Test
    func `A file may end where its last part ends`() throws {
        #expect(throws: Error.offset) { try Attributes(Fixture.hex("49492a0008000000")) }
        #expect(throws: Error.offset) { try Attributes(Fixture.hex("49492a00080000000000")) }
        #expect(try Attributes(Fixture.hex("49492a0008000000000000000000")).primary == Directory())
        let empty = Fixture.file(.little, [(0x0201, 4, 1, Fixture.long(38)), (0x0202, 4, 1, Fixture.long(0))])
        #expect(try Attributes(empty).primary == Directory([Entry(.jpeg, .blocks([[]]))]))
    }

    @Test
    func `Values together may claim every byte of a file and no more`() throws {
        let whole = (tag: UInt32(0xC000), kind: UInt32(1), count: UInt32(38), field: Fixture.long(0))
        let more = (tag: UInt32(0xC001), kind: UInt32(1), count: UInt32(5), field: Fixture.long(0))
        let few = (tag: UInt32(0xC001), kind: UInt32(1), count: UInt32(4), field: Fixture.long(0))
        #expect(throws: Error.overlap) { try Attributes(Fixture.file(.little, [whole, more])) }
        #expect(try Attributes(Fixture.file(.little, [whole, few])).primary.entries.count == 2)
        let strips = Fixture.file(
            .little,
            [(0x0111, 4, 2, Fixture.long(38)), (0x0117, 4, 2, Fixture.long(46))],
            tail: Fixture.long(0) + Fixture.long(0) + Fixture.long(30) + Fixture.long(30)
        )
        #expect(throws: Error.overlap) { try Attributes(strips) }
    }

    @Test(arguments: Corpus.pictures)
    func `A picture gives the tags metadata-extractor lists for it`(_ picture: Corpus.Picture) async throws {
        let file = try await Corpus.fetch(picture.path)
        let listing = try await Corpus.fetch(Corpus.listing(of: picture.path))
        let block = try #require(Picture.exif(file))
        let differences = Comparison.differences(
            block.map(Byte.init(bitPattern:)),
            String(decoding: listing, as: UTF8.self)
        )
        #expect(differences == picture.differences, "\(picture.reason ?? "no difference is known")")
    }
}
