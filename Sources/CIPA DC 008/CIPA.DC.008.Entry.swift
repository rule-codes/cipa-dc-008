extension CIPA.DC.`008` {
    @frozen public struct Entry: Hashable, Sendable {
        public var tag: Tag
        public var value: Value

        public init(_ tag: Tag, _ value: Value) {
            self.tag = tag
            self.value = value
        }
    }
}
