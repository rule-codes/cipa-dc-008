import CIPA_DC_008
import Testing

@Suite
struct `CIPA.DC.008.Position Tests` {
    typealias Attributes = CIPA.DC.`008`.Attributes
    typealias Position = CIPA.DC.`008`.Position

    @Test
    func `A position is written in degrees, minutes and seconds and read again`() throws {
        for (latitude, longitude, altitude) in [
            (52.370_216, -4.895_168, 1.5), (-33.999_999_999_9, 151.2, -0.25), (90, -180, nil), (0, 0, 0),
        ] as [(Double, Double, Double?)] {
            var attributes = Attributes()
            attributes.position = Position(latitude: .init(latitude), longitude: .init(longitude), altitude: altitude)
            let read = try #require(try Attributes(attributes.serialize()).position)
            #expect(abs(read.latitude.underlying - latitude) < 1e-9)
            #expect(abs(read.longitude.underlying - longitude) < 1e-9)
            #expect(read.altitude == altitude)
        }
    }

    @Test
    func `The parts of a known position`() {
        var attributes = Attributes()
        attributes.position = Position(latitude: .init(-1.5), longitude: .init(10.0125))
        #expect(attributes.gps?[.latitudeReference]?.text == "S")
        #expect(attributes.gps?[.latitude] == .rational([.init(1, 1), .init(30, 1), .init(0, 1_000_000)]))
        #expect(attributes.gps?[.longitude] == .rational([.init(10, 1), .init(0, 1), .init(45_000_000, 1_000_000)]))
        #expect(attributes.gps?[.altitude] == nil)
        #expect(attributes.gps?[.gpsVersion] == .byte([2, 4, 0, 0].map(Byte.init(bitPattern:))))
    }

    @Test
    func `Removing a position keeps the other tags`() {
        var attributes = Attributes()
        attributes.position = nil
        #expect(attributes.gps == nil)
        attributes.position = Position(latitude: .init(1), longitude: .init(2), altitude: 3)
        attributes.position = nil
        #expect(attributes.position == nil)
        #expect(attributes.gps?.entries.map(\.tag) == [.gpsVersion])
    }

    @Test
    func `A place that is not on the globe is refused`() {
        #expect(Position(latitude: .init(90.1), longitude: .init(0)) == nil)
        #expect(Position(latitude: .init(0), longitude: .init(-180.1)) == nil)
        #expect(Position(latitude: .init(.nan), longitude: .init(0)) == nil)
        #expect(Position(latitude: .init(0), longitude: .init(0), altitude: .infinity) == nil)
    }

    @Test
    func `A part over zero, a missing side or an unknown side gives no position`() {
        var attributes = Attributes()
        attributes.position = Position(latitude: .init(1), longitude: .init(2), altitude: 3)
        var changed = attributes
        changed.gps?[.latitude] = .rational([.init(1, 1), .init(0, 0), .init(0, 1)])
        #expect(changed.position == nil)
        changed = attributes
        changed.gps?[.longitudeReference] = nil
        #expect(changed.position == nil)
        changed.gps?[.longitudeReference] = .text("Q")
        #expect(changed.position == nil)
        changed = attributes
        changed.gps?[.altitudeReference] = .byte([Byte(bitPattern: 2)])
        #expect(changed.position?.altitude == nil)
        #expect(changed.position != nil)
    }

    @Test
    func `An altitude without a reference is above the sea, and one of another form is unknown`() {
        var attributes = Attributes()
        attributes.position = Position(latitude: .init(1), longitude: .init(2), altitude: -3)
        #expect(attributes.position?.altitude == -3)
        attributes.gps?[.altitudeReference] = nil
        #expect(attributes.position?.altitude == 3)
        for value: CIPA.DC.`008`.Value in [.short([1]), .byte([]), .byte([1, 1].map(Byte.init(bitPattern:)))] {
            attributes.gps?[.altitudeReference] = value
            #expect(attributes.position?.altitude == nil)
            #expect(attributes.position != nil)
        }
    }

    @Test
    func `The largest position and altitude are written whole`() {
        var attributes = Attributes()
        attributes.position = Position(latitude: .init(-90), longitude: .init(180), altitude: 4_000_000)
        #expect(attributes.gps?[.latitude] == .rational([.init(90, 1), .init(0, 1), .init(0, 1_000_000)]))
        #expect(attributes.gps?[.longitude] == .rational([.init(180, 1), .init(0, 1), .init(0, 1_000_000)]))
        #expect(attributes.gps?[.altitude] == .rational([.init(4_000_000_000, 1000)]))
        #expect(Position(latitude: .init(0), longitude: .init(0), altitude: 4_000_000.001) == nil)
        #expect(Position(latitude: .init(0), longitude: .init(0), altitude: .nan) == nil)
    }
}
