import CIPA_DC_008

enum Comparison {
    typealias Directory = CIPA.DC.`008`.Directory
    typealias Tag = CIPA.DC.`008`.Tag

    struct Line {
        let directory: String
        let tag: Tag
        let text: String
    }

    static let directories = ["Exif IFD0", "Exif SubIFD", "Exif Thumbnail", "GPS", "Interoperability"]

    static func lines(_ listing: String) -> [Line] {
        listing.split(whereSeparator: \.isNewline).compactMap { line in
            guard line.first == "[", let close = line.firstIndex(of: "]") else { return nil }
            let head = line[line.index(after: line.startIndex)..<close]
            guard let name = directories.first(where: { head.hasPrefix("\($0) - 0x") }),
                let code = UInt16(head.dropFirst(name.count + 5), radix: 16),
                let equals = line[close...].firstIndex(of: "=")
            else { return nil }
            let text = String(line[line.index(after: equals)...].dropFirst())
            return Line(directory: name, tag: Tag(rawValue: code), text: text)
        }
    }

    static func read(_ attributes: CIPA.DC.`008`.Attributes) -> [String: Directory] {
        var read = ["Exif IFD0": attributes.primary]
        read["Exif SubIFD"] = attributes.exif
        read["GPS"] = attributes.gps
        read["Exif Thumbnail"] = attributes.thumbnail
        if case .directory(let directory)? = attributes.exif?[.interoperability] {
            read["Interoperability"] = directory
        }
        return read
    }

    static func differences(_ block: [Byte], _ listing: String) -> [String] {
        let listed = lines(listing)
        let attributes: CIPA.DC.`008`.Attributes
        do throws(CIPA.DC.`008`.Error) {
            attributes = try CIPA.DC.`008`.Attributes(block)
        } catch {
            return ["refused \(name(error))"]
        }
        var differences: [String] = []
        let read = read(attributes)
        for name in directories {
            let lines = listed.filter { $0.directory == name }
            var tags = Set<UInt16>()
            for entry in read[name]?.entries ?? [] {
                if case .directory = entry.value { continue }
                tags.insert(entry.tag.rawValue)
                if case .blocks = entry.value { tags.insert(entry.tag == .jpeg ? 0x0202 : 0x0117) }
            }
            let expected = Set(lines.map(\.tag.rawValue)).subtracting([0x8769, 0x8825, 0xA005])
            if name == "Exif SubIFD", attributes.primary[.children] != nil { continue }
            for tag in expected.subtracting(tags).sorted() { differences.append("\(name) \(hex(tag)) only listed") }
            for tag in tags.subtracting(expected).subtracting([0x014A, 0x02BC, 0x83BB, 0x8649, 0x8773, 0x927C, 0xC4A5]).sorted() { differences.append("\(name) \(hex(tag)) only read") }
            for line in lines {
                guard let value = read[name]?[line.tag], let ours = shown(value, line) else { continue }
                if ours != trimmed(line.text) {
                    differences.append("\(name) \(hex(line.tag.rawValue)) read \(ours.debugDescription) listed \(line.text.debugDescription)")
                }
            }
        }
        return differences + typed(attributes, listed)
    }

    static let orientations = [
        "Top, left side (Horizontal / normal)", "Top, right side (Mirror horizontal)",
        "Bottom, right side (Rotate 180)", "Bottom, left side (Mirror vertical)",
        "Left side, top (Mirror horizontal and rotate 270 CW)", "Right side, top (Rotate 90 CW)",
        "Right side, bottom (Mirror horizontal and rotate 90 CW)", "Left side, bottom (Rotate 270 CW)",
    ]

    static func typed(_ attributes: CIPA.DC.`008`.Attributes, _ listed: [Line]) -> [String] {
        func text(_ directory: String, _ tag: UInt16) -> String? {
            listed.first { $0.directory == directory && $0.tag.rawValue == tag }?.text
        }
        var differences: [String] = []
        if let orientation = attributes.orientation, let text = text("Exif IFD0", 0x0112),
            orientations[Int(orientation.rawValue) - 1] != text
        {
            differences.append("orientation \(orientation.rawValue) listed \(text.debugDescription)")
        }
        if let position = attributes.position {
            for (name, read, tag) in [("latitude", position.latitude, 2), ("longitude", position.longitude, 4)] {
                guard let text = text("GPS", UInt16(tag)), let listed = degrees(text),
                    abs(read.underlying.magnitude - listed) > 0.0001
                else { continue }
                differences.append("\(name) \(read.underlying) listed \(text.debugDescription)")
            }
        }
        if let date = attributes[.original], let text = text("Exif SubIFD", 0x9003) {
            let moment = date.moment
            let parts = [
                Int(moment.year), Int(moment.month), Int(moment.day),
                moment.hour.value, moment.minute.value, moment.second.value,
            ]
            if parts != text.split(whereSeparator: { $0 == ":" || $0 == " " }).compactMap({ Int($0) }) {
                differences.append("original date \(parts) listed \(text.debugDescription)")
            }
        }
        return differences
    }

    static func degrees(_ text: String) -> Double? {
        let parts = text.split(whereSeparator: { "°'\" ".contains($0) }).compactMap { Double($0) }
        guard parts.count == 3 else { return nil }
        return parts[0].magnitude + parts[1].magnitude / 60 + parts[2].magnitude / 3600
    }

    static func shown(_ value: CIPA.DC.`008`.Value, _ line: Line) -> String? {
        let words = line.text.split(separator: " ")
        if line.directory == "Interoperability" && line.tag.rawValue == 1 { return nil }
        if line.directory == "GPS" && [0x0001, 0x0003, 0x0009, 0x000A, 0x000C, 0x000E, 0x0010, 0x0017].contains(line.tag.rawValue) { return nil }
        switch value {
        case .ascii, .utf8:
            return value.text.map(trimmed)

        case .short, .long:
            guard let numbers = value.numbers, numbers.count == 1, let first = words.first, UInt32(first) != nil else {
                return nil
            }
            return ([String(numbers[0])] + words.dropFirst().map(String.init)).joined(separator: " ")

        default: return nil
        }
    }

    static func trimmed(_ text: String) -> String {
        String(String(text.drop(while: \.isWhitespace).reversed()).drop(while: \.isWhitespace).reversed())
    }

    static func name(_ error: CIPA.DC.`008`.Error) -> String {
        switch error {
        case .signature: "signature"
        case .offset: "offset"
        case .count: "count"
        case .cycle: "cycle"
        case .overlap: "overlap"
        case .size: "size"
        case .duplicate(let tag): "duplicate \(hex(tag.rawValue))"
        case .pointer(let tag): "pointer \(hex(tag.rawValue))"
        case .kind(let tag): "kind \(hex(tag.rawValue))"
        }
    }

    static func hex(_ tag: UInt16) -> String {
        let digits = String(tag, radix: 16)
        return "0x" + String(repeating: "0", count: 4 - digits.count) + digits
    }
}
