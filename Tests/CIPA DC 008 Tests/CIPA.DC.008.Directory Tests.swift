import CIPA_DC_008
import Testing

@Suite
struct `CIPA.DC.008.Directory Tests` {
    typealias Directory = CIPA.DC.`008`.Directory
    typealias Entry = CIPA.DC.`008`.Entry

    @Test
    func `Entries stand in the order of their tags`() throws {
        var directory = try Directory([Entry(.exif, .short([2])), Entry(.width, .short([1]))])
        directory[.orientation] = .short([3])
        directory[.width] = .short([4])
        #expect(directory.entries.map(\.tag) == [.width, .orientation, .exif])
        #expect(directory[.width] == .short([4]))
        directory[.orientation] = nil
        directory[.height] = nil
        #expect(directory.entries.map(\.tag) == [.width, .exif])
    }

    @Test
    func `A tag that stands twice is refused`() {
        #expect(throws: CIPA.DC.`008`.Error.duplicate(.width)) {
            try Directory([Entry(.width, .short([1])), Entry(.height, .short([1])), Entry(.width, .short([2]))])
        }
    }
}
