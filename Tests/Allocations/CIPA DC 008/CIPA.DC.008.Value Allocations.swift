#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import CIPA_DC_008
    import Testing

    extension Allocations {
        @Testing::Test
        func `Value.text(_:) allocates its bytes once`() {
            let text = "a"
            Self.record("CIPA.DC.`008`.Value.text(_:)", expected: 1) {
                Benchmark.consume(CIPA.DC.`008`.Value.text(text))
            }
        }
    }
#endif
