public import Angle
internal import Byte

extension CIPA.DC.`008` {
    public struct Position: Hashable, Sendable {
        public let latitude: Angle.Degree.Value<Double>
        public let longitude: Angle.Degree.Value<Double>
        public let altitude: Double?

        public init?(
            latitude: Angle.Degree.Value<Double>,
            longitude: Angle.Degree.Value<Double>,
            altitude: Double? = nil
        ) {
            guard latitude.underlying.magnitude <= 90, longitude.underlying.magnitude <= 180 else { return nil }
            guard altitude.map({ $0.magnitude <= 4_000_000 }) ?? true else { return nil }
            self.latitude = latitude
            self.longitude = longitude
            self.altitude = altitude
        }
    }
}

extension CIPA.DC.`008`.Position {
    init?(_ directory: CIPA.DC.`008`.Directory) {
        guard
            let latitude = Self.angle(directory[.latitude], directory[.latitudeReference], positive: "N", negative: "S"),
            let longitude = Self.angle(directory[.longitude], directory[.longitudeReference], positive: "E", negative: "W")
        else { return nil }
        self.init(
            latitude: Angle.Degree.Value(latitude),
            longitude: Angle.Degree.Value(longitude),
            altitude: Self.altitude(directory[.altitude], directory[.altitudeReference])
        )
    }

    private static func angle(
        _ value: CIPA.DC.`008`.Value?,
        _ reference: CIPA.DC.`008`.Value?,
        positive: String,
        negative: String
    ) -> Double? {
        guard case .rational(let parts)? = value, parts.count == 3, let degrees = parts[0].quotient,
            let minutes = parts[1].quotient, let seconds = parts[2].quotient, let side = reference?.text
        else { return nil }
        let angle = (degrees * 3600 + minutes * 60 + seconds) / 3600
        return side == positive ? angle : side == negative ? -angle : nil
    }

    private static func altitude(_ value: CIPA.DC.`008`.Value?, _ reference: CIPA.DC.`008`.Value?) -> Double? {
        guard case .rational(let parts)? = value, parts.count == 1, let height = parts[0].quotient else { return nil }
        guard let reference else { return height }
        guard case .byte(let codes) = reference, codes.count == 1 else { return nil }
        return switch codes[0].bitPattern {
        case 0: height
        case 1: -height
        default: nil
        }
    }

    private static func parts(_ angle: Double) -> CIPA.DC.`008`.Value {
        let total = UInt64((angle.magnitude * 3_600_000_000).rounded())
        return .rational([
            CIPA.DC.`008`.Rational(UInt32(truncatingIfNeeded: total / 3_600_000_000), 1),
            CIPA.DC.`008`.Rational(UInt32(total / 60_000_000 % 60), 1),
            CIPA.DC.`008`.Rational(UInt32(total % 60_000_000), 1_000_000),
        ])
    }

    func write(to directory: inout CIPA.DC.`008`.Directory) {
        directory[.latitudeReference] = .text(latitude.underlying < 0 ? "S" : "N")
        directory[.latitude] = Self.parts(latitude.underlying)
        directory[.longitudeReference] = .text(longitude.underlying < 0 ? "W" : "E")
        directory[.longitude] = Self.parts(longitude.underlying)
        directory[.altitudeReference] = altitude.map { .byte([Byte(bitPattern: $0 < 0 ? 1 : 0)]) }
        directory[.altitude] = altitude.map {
            .rational([CIPA.DC.`008`.Rational(UInt32(($0.magnitude * 1000).rounded()), 1000)])
        }
    }
}

extension CIPA.DC.`008`.Attributes {
    public var position: CIPA.DC.`008`.Position? {
        get { gps.flatMap { CIPA.DC.`008`.Position($0) } }
        set {
            guard newValue != nil || gps != nil else { return }
            var directory = gps ?? .gps
            if let newValue {
                newValue.write(to: &directory)
            } else {
                for tag: CIPA.DC.`008`.Tag in [
                    .latitudeReference, .latitude, .longitudeReference, .longitude, .altitudeReference, .altitude,
                ] {
                    directory[tag] = nil
                }
            }
            gps = directory
        }
    }
}
