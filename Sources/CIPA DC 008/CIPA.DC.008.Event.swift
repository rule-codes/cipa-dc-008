extension CIPA.DC.`008` {
    @frozen public enum Event: Hashable, CaseIterable, Sendable {
        case modified
        case original
        case digitized
    }
}

extension CIPA.DC.`008`.Event {
    var tags: (moment: CIPA.DC.`008`.Tag, fraction: CIPA.DC.`008`.Tag, zone: CIPA.DC.`008`.Tag) {
        switch self {
        case .modified: (.modified, .modifiedFraction, .modifiedZone)
        case .original: (.original, .originalFraction, .originalZone)
        case .digitized: (.digitized, .digitizedFraction, .digitizedZone)
        }
    }
}
