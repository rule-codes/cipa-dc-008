public import Byte

extension CIPA.DC.`008` {
    @frozen public enum Value: Hashable, Sendable {
        case byte([Byte])
        case ascii([Byte])
        case short([UInt16])
        case long([UInt32])
        case rational([Rational<UInt32>])
        case undefined([Byte])
        case slong([Int32])
        case srational([Rational<Int32>])
        case utf8([Byte])
        case directory(Directory)
        case blocks([[Byte]])
        case unknown(kind: UInt16, count: UInt32, field: [Byte])
    }
}

extension CIPA.DC.`008`.Value {
    public static func text(_ text: String) -> Self {
        let bytes = [Byte](utf8: text) + [Byte(bitPattern: 0)]
        return text.utf8.allSatisfy { $0 < 0x80 } ? .ascii(bytes) : .utf8(bytes)
    }

    public var text: String? {
        switch self {
        case .ascii(let bytes), .utf8(let bytes):
            String(decoding: bytes.prefix { $0.bitPattern != 0 }.map(\.bitPattern), as: UTF8.self)

        default: nil
        }
    }

    public var numbers: [UInt32]? {
        switch self {
        case .short(let values): values.map(UInt32.init)
        case .long(let values): values
        default: nil
        }
    }

    var number: UInt32? {
        guard let numbers, numbers.count == 1 else { return nil }
        return numbers[0]
    }
}
