import CIPA_DC_008
import Testing

@Suite
struct `CIPA.DC.008.Date Tests` {
    typealias Attributes = CIPA.DC.`008`.Attributes
    typealias Date = CIPA.DC.`008`.Date

    static func moment(_ year: Int, nanosecond: Int = 0) throws -> Calendar.Gregorian.Moment {
        try Calendar.Gregorian.Moment(
            year: year,
            month: 2,
            day: 3,
            hour: 4,
            minute: 5,
            second: 6,
            millisecond: 70,
            microsecond: 0,
            nanosecond: nanosecond
        )
    }

    @Test
    func `A date is written as its three tags and read again`() throws {
        for event in CIPA.DC.`008`.Event.allCases {
            for (zone, text) in [(-12600, "-03:30"), (0, "+00:00"), (50400, "+14:00")] {
                var attributes = Attributes()
                let date = try #require(Date(Self.moment(987, nanosecond: 1), zone: .seconds(zone)))
                attributes[event] = date
                #expect(attributes[event] == date)
                let texts = (attributes.primary.entries + (attributes.exif?.entries ?? [])).compactMap(\.value.text)
                #expect(Set(texts) == ["0987:02:03 04:05:06", "070000001", text])
                #expect(try Attributes(attributes.serialize()) == attributes)
            }
        }
    }

    @Test
    func `A new date without a fraction or zone removes the old ones`() throws {
        var attributes = Attributes()
        attributes[.modified] = try Date(Self.moment(2024), zone: .utc)
        #expect(attributes.exif?.entries.count == 3)
        attributes[.modified] = nil
        #expect(attributes[.modified] == nil)
        #expect(attributes.primary[.modified] == nil)
        #expect(attributes.exif?.entries.count == 1)
    }

    @Test
    func `A date alone makes no Exif directory`() throws {
        var attributes = Attributes()
        attributes[.modified] = Date(try Calendar.Gregorian.Moment(year: 2024, month: 2, day: 3, hour: 0, minute: 0, second: 0))
        #expect(attributes.exif == nil)
        #expect(attributes.primary[.modified]?.text == "2024:02:03 00:00:00")
    }

    @Test
    func `An unknown or malformed date is none`() {
        var attributes = Attributes()
        for text in ["    :  :     :  :  ", "2024:13:01 00:00:00", "2024:02:30 00:00:00", "2024:01:01 24:00:00", "2024-01-01 00:00:00", "2024:01:01", ""] {
            attributes.primary[.modified] = .text(text)
            #expect(attributes[.modified] == nil)
        }
    }

    @Test
    func `A malformed zone or fraction leaves the date`() throws {
        var attributes = Attributes()
        attributes[.original] = Date(try Self.moment(2024))
        for text in ["   :  ", "+1:00", "01:00", "+24:00", "+01:60", "+01:000"] {
            attributes.exif?[.originalZone] = .text(text)
            attributes.exif?[.originalFraction] = .text("  ")
            let date = try #require(attributes[.original])
            #expect(date.zone == nil)
            #expect(date.moment.totalNanoseconds == 0)
        }
    }

    @Test
    func `A date that the text cannot hold is refused`() throws {
        #expect(Date(try Self.moment(10_000)) == nil)
        #expect(Date(try Self.moment(-1)) == nil)
        #expect(Date(try Self.moment(2024), zone: .seconds(30)) == nil)
        #expect(Date(try Self.moment(2024), zone: .seconds(86_400)) == nil)
    }

    @Test
    func `A fraction counts its digits from the left and ends at the first other sign`() throws {
        var attributes = Attributes()
        attributes[.original] = Date(try Self.moment(2024))
        for (text, nanoseconds) in [
            ("5", 500_000_000), ("123456789", 123_456_789), ("1234567899", 123_456_789), ("000000001", 1), ("12 4", 120_000_000),
        ] {
            attributes.exif?[.originalFraction] = .text(text)
            #expect(attributes[.original]?.moment.totalNanoseconds == nanoseconds)
        }
    }

    @Test
    func `The farthest zones that the text can hold`() throws {
        for (seconds, text) in [(86_340, "+23:59"), (-86_340, "-23:59")] {
            let zone = try Time.Zone.seconds(seconds)
            var attributes = Attributes()
            attributes[.original] = Date(try Self.moment(2024), zone: zone)
            #expect(attributes.exif?[.originalZone]?.text == text)
            #expect(attributes[.original]?.zone == zone)
        }
    }
}
