extension CIPA.DC.`008` {
    @frozen public struct Directory: Hashable, Sendable {
        public private(set) var entries: [Entry]

        public init() {
            self.entries = []
        }

        public init(_ entries: [Entry]) throws(Error) {
            if zip(entries, entries.dropFirst()).allSatisfy({ $0.tag < $1.tag }) {
                self.entries = entries
                return
            }
            let sorted = entries.sorted { $0.tag < $1.tag }
            for (entry, next) in zip(sorted, sorted.dropFirst()) where entry.tag == next.tag {
                throw .duplicate(entry.tag)
            }
            self.entries = sorted
        }
    }
}

extension CIPA.DC.`008`.Directory {
    public subscript(tag: CIPA.DC.`008`.Tag) -> CIPA.DC.`008`.Value? {
        get { entries.first { $0.tag == tag }?.value }
        set {
            guard let index = entries.firstIndex(where: { $0.tag >= tag }) else {
                if let newValue { entries.append(CIPA.DC.`008`.Entry(tag, newValue)) }
                return
            }
            switch (newValue, entries[index].tag == tag) {
            case (let value?, true): entries[index].value = value
            case (let value?, false): entries.insert(CIPA.DC.`008`.Entry(tag, value), at: index)
            case (nil, true): entries.remove(at: index)
            case (nil, false): break
            }
        }
    }
}
