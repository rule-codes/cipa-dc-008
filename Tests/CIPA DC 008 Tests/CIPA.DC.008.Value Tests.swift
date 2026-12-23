import CIPA_DC_008
import Testing

@Suite
struct `CIPA.DC.008.Value Tests` {
    typealias Value = CIPA.DC.`008`.Value

    @Test
    func `Text is ASCII where it can be and UTF-8 elsewhere, and ends at its zero`() {
        #expect(Value.text("ab") == .ascii([Byte](utf8: "ab\0")))
        #expect(Value.text("é") == .utf8([Byte](utf8: "é\0")))
        #expect(Value.text("é").text == "é")
        #expect(Value.ascii([Byte](utf8: "ab\0cd")).text == "ab")
        #expect(Value.undefined([Byte](utf8: "ab")).text == nil)
    }

    @Test
    func `Numbers come from both widths`() {
        #expect(Value.short([1, 2]).numbers == [1, 2])
        #expect(Value.long([3]).numbers == [3])
        #expect(Value.slong([3]).numbers == nil)
    }
}
