extension CIPA.DC.`008` {
    @frozen public enum Error: Swift.Error, Hashable {
        case signature
        case offset
        case count
        case cycle
        case overlap
        case size
        case duplicate(Tag)
        case pointer(Tag)
        case kind(Tag)
    }
}
