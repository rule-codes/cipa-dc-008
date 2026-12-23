public import Symmetry

extension CIPA.DC.`008` {
    @frozen public enum Orientation: UInt16, Hashable, CaseIterable, Sendable {
        case topLeft = 1
        case topRight = 2
        case bottomRight = 3
        case bottomLeft = 4
        case leftTop = 5
        case rightTop = 6
        case rightBottom = 7
        case leftBottom = 8
    }
}

extension CIPA.DC.`008`.Orientation {
    var value: CIPA.DC.`008`.Value { .short([rawValue]) }

    public var mirrored: Bool {
        switch self {
        case .topRight, .bottomLeft, .leftTop, .rightBottom: true
        case .topLeft, .bottomRight, .rightTop, .leftBottom: false
        }
    }

    public var clockwise: Symmetry.Phase {
        switch self {
        case .topLeft, .topRight: .zero
        case .rightTop, .rightBottom: .quarter
        case .bottomRight, .bottomLeft: .half
        case .leftTop, .leftBottom: .threeQuarter
        }
    }
}

extension CIPA.DC.`008`.Attributes {
    public var orientation: CIPA.DC.`008`.Orientation? {
        get {
            guard let number = primary[.orientation]?.number, let code = UInt16(exactly: number) else { return nil }
            return CIPA.DC.`008`.Orientation(rawValue: code)
        }
        set { primary[.orientation] = newValue?.value }
    }
}
