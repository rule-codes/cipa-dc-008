import CIPA_DC_008
import Testing

@Suite
struct `CIPA.DC.008.Rational Tests` {
    @Test
    func `A quotient over zero is unknown`() {
        #expect(CIPA.DC.`008`.Rational<Int32>(-1, 4).quotient == -0.25)
        #expect(CIPA.DC.`008`.Rational<UInt32>(0, 0).quotient == nil)
    }

    @Test
    func `Equal quotients of other parts stay apart`() {
        #expect(CIPA.DC.`008`.Rational<UInt32>(1, 100) != CIPA.DC.`008`.Rational<UInt32>(10, 1000))
    }
}
