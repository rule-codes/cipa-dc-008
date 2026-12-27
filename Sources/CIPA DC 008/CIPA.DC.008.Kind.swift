extension CIPA.DC.`008` {
    @frozen public enum Kind: UInt16, Hashable, CaseIterable {
        case byte = 1
        case ascii = 2
        case short = 3
        case long = 4
        case rational = 5
        case undefined = 7
        case slong = 9
        case srational = 10
        case utf8 = 129
    }
}

extension CIPA.DC.`008`.Kind {
    var code: UInt16 { rawValue }

    var width: UInt8 {
        switch self {
        case .byte, .ascii, .undefined, .utf8: 1
        case .short: 2
        case .long, .slong: 4
        case .rational, .srational: 8
        }
    }
}
