public import Calendar_Gregorian
public import Time

extension CIPA.DC.`008` {
    public struct Date: Hashable, Sendable {
        public let moment: Calendar.Gregorian.Moment
        public let zone: Time.Zone?

        public init?(_ moment: Calendar.Gregorian.Moment, zone: Time.Zone? = nil) {
            guard (0...9999).contains(Int(moment.year)) else { return nil }
            guard zone.map({ abs($0.hours) < 24 && $0.description.utf8.count == 6 }) ?? true else { return nil }
            self.moment = moment
            self.zone = zone
        }
    }
}

extension CIPA.DC.`008`.Date {
    init?(moment: String, fraction: String?, zone: String?) {
        guard let fields = Self.numbers(moment, in: "0000:00:00 00:00:00") else { return nil }
        let nanoseconds = fraction.map(Self.nanoseconds) ?? 0
        let instant: Calendar.Gregorian.Moment
        do throws(Calendar.Gregorian.Moment.Error) {
            instant = try Calendar.Gregorian.Moment(
                year: fields[0],
                month: fields[1],
                day: fields[2],
                hour: fields[3],
                minute: fields[4],
                second: fields[5],
                millisecond: nanoseconds / 1_000_000,
                microsecond: nanoseconds / 1_000 % 1_000,
                nanosecond: nanoseconds % 1_000
            )
        } catch { return nil }
        self.init(instant, zone: zone.flatMap(Self.zone))
    }

    private static func zone(_ text: String) -> Time.Zone? {
        guard let sign = text.utf8.first, sign == UInt8(ascii: "+") || sign == UInt8(ascii: "-") else { return nil }
        guard let fields = numbers(text.dropFirst(), in: "00:00"), fields[0] < 24, fields[1] < 60 else { return nil }
        let seconds = fields[0] * 3600 + fields[1] * 60
        return .seconds(Difference(exactly: sign == UInt8(ascii: "-") ? -seconds : seconds))
    }

    private static func numbers(_ text: some StringProtocol, in pattern: String) -> [Int]? {
        guard text.utf8.count == pattern.utf8.count else { return nil }
        var numbers = [0]
        for (byte, form) in zip(text.utf8, pattern.utf8) {
            guard form == UInt8(ascii: "0") else {
                guard byte == form else { return nil }
                numbers.append(0)
                continue
            }
            guard (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) else { return nil }
            numbers[numbers.endIndex - 1] = numbers[numbers.endIndex - 1] * 10 + Int(byte - UInt8(ascii: "0"))
        }
        return numbers
    }

    private static func nanoseconds(_ text: String) -> Int {
        var value = 0
        var place = 100_000_000
        for byte in text.utf8 {
            guard (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) else { break }
            value += Int(byte - UInt8(ascii: "0")) * place
            place /= 10
        }
        return value
    }
}

extension CIPA.DC.`008`.Date {
    var text: String {
        let date = "\(Self.digits(Int(moment.year), 4)):\(Self.digits(Int(moment.month), 2)):\(Self.digits(Int(moment.day), 2))"
        let hour = Self.digits(moment.hour.value, 2)
        return "\(date) \(hour):\(Self.digits(moment.minute.value, 2)):\(Self.digits(moment.second.value, 2))"
    }

    var fraction: String? {
        let nanoseconds = moment.totalNanoseconds
        guard nanoseconds > 0 else { return nil }
        var digits = Self.digits(nanoseconds, 9)
        while digits.utf8.last == UInt8(ascii: "0") { digits.removeLast() }
        return digits
    }

    private static func digits(_ number: Int, _ width: Int) -> String {
        let digits = String(number)
        return String(repeating: "0", count: max(0, width - digits.utf8.count)) + digits
    }
}

extension CIPA.DC.`008`.Attributes {
    public subscript(event: CIPA.DC.`008`.Event) -> CIPA.DC.`008`.Date? {
        get {
            let directory = event == .modified ? primary : exif
            guard let moment = directory?[event.tags.moment]?.text else { return nil }
            return CIPA.DC.`008`.Date(
                moment: moment,
                fraction: exif?[event.tags.fraction]?.text,
                zone: exif?[event.tags.zone]?.text
            )
        }
        set {
            let moment = newValue.map { CIPA.DC.`008`.Value.text($0.text) }
            if event == .modified { primary[event.tags.moment] = moment } else { set(moment, at: event.tags.moment) }
            set(newValue?.fraction.map(CIPA.DC.`008`.Value.text), at: event.tags.fraction)
            set(newValue?.zone.map { .text($0.description) }, at: event.tags.zone)
        }
    }
}
