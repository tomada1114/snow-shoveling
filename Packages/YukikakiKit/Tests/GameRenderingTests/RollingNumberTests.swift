import GameRendering
import Testing

@Suite("RollingNumber")
struct RollingNumberTests {
    @Test func `it passes through the middle and lands on the target`() {
        var number = RollingNumber(1_000)

        number.roll(to: 900, seconds: 0.3)
        #expect(number.value == 1_000)
        number.advance(by: 0.15)
        #expect(number.value == 950)
        number.advance(by: 0.15)
        #expect(number.value == 900)
        number.advance(by: 10)
        #expect(number.value == 900)
    }

    @Test func `a new target on the way starts from what is shown, never going back`() {
        var number = RollingNumber(1_000_000_000)
        var shown = [number.value]
        for step in 1 ... 40 {
            if step <= 20 {
                number.roll(to: 1_000_000_000 - step * 7, seconds: 0.3)
            }
            number.advance(by: 0.03)
            shown.append(number.value)
        }

        #expect(shown == shown.sorted(by: >))
        #expect(number.value == 999_999_860)
    }

    @Test func `rolling to the same target does not restart the roll`() {
        var number = RollingNumber(0)

        number.roll(to: 100, seconds: 1)
        number.advance(by: 0.5)
        number.roll(to: 100, seconds: 1)
        number.advance(by: 0.5)

        #expect(number.value == 100)
    }
}
