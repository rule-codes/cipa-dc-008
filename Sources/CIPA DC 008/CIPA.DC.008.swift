public import Byte
public import CIPA_DC

extension CIPA.DC {
    @frozen public enum `008` {}
}

extension CIPA.DC.`008` {
    public static let identifier: [Byte] = [0x45, 0x78, 0x69, 0x66, 0x00, 0x00].map(Byte.init(bitPattern:))
}
