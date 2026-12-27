import CIPA_DC_008
import Testing

@Suite
struct `CIPA.DC.008.Orientation Tests` {
    typealias Orientation = CIPA.DC.`008`.Orientation

    @Test
    func `Mirroring and then turning puts the first row and column where the case says`() {
        let corners: [(Orientation, row: [Int], column: [Int])] = [
            (.topLeft, [0, -1], [-1, 0]), (.topRight, [0, -1], [1, 0]),
            (.bottomRight, [0, 1], [1, 0]), (.bottomLeft, [0, 1], [-1, 0]),
            (.leftTop, [-1, 0], [0, -1]), (.rightTop, [1, 0], [0, -1]),
            (.rightBottom, [1, 0], [0, 1]), (.leftBottom, [-1, 0], [0, 1]),
        ]
        for (orientation, row, column) in corners {
            func shown(_ side: [Int]) -> [Int] {
                var side = orientation.mirrored ? [-side[0], side[1]] : side
                for _ in 0..<(orientation.clockwise.degrees / 90) { side = [-side[1], side[0]] }
                return side
            }
            #expect(shown([0, -1]) == row)
            #expect(shown([-1, 0]) == column)
        }
        #expect(corners.map(\.0) == Orientation.allCases)
    }

    @Test
    func `An orientation is set, read and removed, and an unknown one is none`() {
        var attributes = CIPA.DC.`008`.Attributes()
        for orientation in Orientation.allCases {
            attributes.orientation = orientation
            #expect(attributes.orientation == orientation)
        }
        attributes.primary[.orientation] = .short([9])
        #expect(attributes.orientation == nil)
        for value: CIPA.DC.`008`.Value in [.short([1, 1]), .short([]), .long([0x1_0001]), .text("1")] {
            attributes.primary[.orientation] = value
            #expect(attributes.orientation == nil)
        }
        attributes.orientation = nil
        #expect(attributes.primary.entries.isEmpty)
    }
}
