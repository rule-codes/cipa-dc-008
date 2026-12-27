public import Calendar_Gregorian
public import Time

extension CIPA.DC.`008` {
    public struct Date: Hashable, Sendable {
        public let moment: Calendar.Gregorian.Moment
        public let zone: Time.Zone?

        public init?(_ moment: Calendar.Gregorian.Moment, zone: Time.Zone? = nil) {
            guard (0...9999).contains(Int(moment.year)) else { return nil }
            guard zone.map({ $0.hours.magnitude < 24 && $0.description.utf8.count == 6 }) ?? true else { return nil }
            self.moment = moment
            self.zone = zone
        }
    }
}

extension CIPA.DC.`008`.Date {
    init?(moment: String, fraction: String?, zone: String?) {
        var text = moment.utf8.makeIterator()
        guard let century = Self.pair(&text), let year = Self.pair(&text),
            text.next() == UInt8(ascii: ":"), let month = Self.pair(&text),
            text.next() == UInt8(ascii: ":"), let day = Self.pair(&text),
            text.next() == UInt8(ascii: " "), let hour = Self.pair(&text),
            text.next() == UInt8(ascii: ":"), let minute = Self.pair(&text),
            text.next() == UInt8(ascii: ":"), let second = Self.pair(&text), text.next() == nil
        else { return nil }
        var digits = (fraction ?? "").utf8.prefix { Self.digit($0) != nil }.makeIterator()
        let instant: Calendar.Gregorian.Moment
        do throws(Calendar.Gregorian.Moment.Error) {
            instant = try Calendar.Gregorian.Moment(
                year: Int(century) * 100 + Int(year),
                month: Int(month),
                day: Int(day),
                hour: Int(hour),
                minute: Int(minute),
                second: Int(second),
                millisecond: Self.thousandths(&digits),
                microsecond: Self.thousandths(&digits),
                nanosecond: Self.thousandths(&digits)
            )
        } catch { return nil }
        self.init(instant, zone: zone.flatMap(Self.zone))
    }

    private static func zone(_ text: String) -> Time.Zone? {
        var text = text.utf8.makeIterator()
        guard let sign = text.next(), sign == UInt8(ascii: "+") || sign == UInt8(ascii: "-"),
            let hours = pair(&text), text.next() == UInt8(ascii: ":"), let minutes = pair(&text), text.next() == nil,
            hours < 24, minutes < 60
        else { return nil }
        let seconds = Int(hours) * 3600 + Int(minutes) * 60
        return .seconds(Difference(exactly: sign == UInt8(ascii: "-") ? -seconds : seconds))
    }

    private static func digit(_ byte: UInt8) -> UInt8? {
        let digit = byte &- UInt8(ascii: "0")
        return digit < 10 ? digit : nil
    }

    private static func pair(_ text: inout String.UTF8View.Iterator) -> UInt16? {
        guard let tens = text.next().flatMap(digit), let ones = text.next().flatMap(digit) else { return nil }
        return UInt16(tens) * 10 + UInt16(ones)
    }

    private static func thousandths(_ digits: inout Substring.UTF8View.Iterator) -> Int {
        let hundreds = digits.next().flatMap(digit) ?? 0
        let tens = digits.next().flatMap(digit) ?? 0
        let ones = digits.next().flatMap(digit) ?? 0
        return Int(hundreds) * 100 + Int(tens) * 10 + Int(ones)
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
        while digits.utf8.last == UInt8(ascii: "0") { _ = digits.popLast() }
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
