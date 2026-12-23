extension CIPA.DC.`008` {
    @frozen public struct Rational<Component: FixedWidthInteger & Sendable>: Hashable, Sendable {
        public var numerator: Component
        public var denominator: Component

        public init(_ numerator: Component, _ denominator: Component) {
            self.numerator = numerator
            self.denominator = denominator
        }
    }
}

extension CIPA.DC.`008`.Rational {
    public var quotient: Double? {
        denominator == 0 ? nil : Double(numerator) / Double(denominator)
    }
}
