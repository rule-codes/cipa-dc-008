import CIPA_DC_008
import Testing

@Suite
struct `CIPA.DC.008.Size Tests` {
    @Test
    func `A size is set, read and removed`() {
        var attributes = CIPA.DC.`008`.Attributes()
        attributes.size = nil
        #expect(attributes.exif == nil)
        attributes.size = CIPA.DC.`008`.Size(width: 70_000, height: 3)
        #expect(attributes.size == CIPA.DC.`008`.Size(width: 70_000, height: 3))
        #expect(attributes.exif?[.version] == .undefined([Byte](utf8: "0300")))
        attributes.size = nil
        #expect(attributes.size == nil)
    }
}
