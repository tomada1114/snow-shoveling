import GameCore
import Testing

@Suite("CountFormat")
struct CountFormatTests {
    @Test(arguments: [
        (0, "0"), (999, "999"), (1_000, "1,000"), (49_000, "49,000"),
        (999_999_999, "999,999,999"), (1_000_000_000, "1,000,000,000"), (-1_234, "-1,234"),
    ])
    func `counts are grouped by thousands`(value: Int, text: String) {
        #expect(CountFormat.grouped(value) == text)
    }

    @Test(arguments: [
        (0, "0 KB"), (999, "999 KB"), (1_000, "1.0 MB"), (1_999, "1.9 MB"),
        (999_999, "999.9 MB"), (1_000_000, "1.0 GB"), (2_500_000_000, "2.5 TB"),
        (1_000_000_000_000, "1,000.0 TB"),
    ])
    func `free space climbs units and never rounds up`(kilobytes: Int, text: String) {
        #expect(CountFormat.storage(kilobytes: kilobytes) == text)
    }
}
