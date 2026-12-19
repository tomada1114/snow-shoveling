import CoreGraphics
import GameRendering
import Testing

@Suite("BoardLayout")
struct BoardLayoutTests {
    private let layout = BoardLayout(
        size: CGSize(width: 390, height: 844), safeArea: SafeArea(top: 59, bottom: 34),
        rowHeight: 56,
    )

    @Test func `the header sits under the safe area and rows start right below it`() {
        #expect(layout.headerFrame == CGRect(x: 0, y: 689, width: 390, height: 96))
        #expect(layout.listTop == 689)
        #expect(layout.rowCenter(at: 0) == CGPoint(x: 195, y: 661))
        #expect(layout.rowCenter(at: 1) == CGPoint(x: 195, y: 605))
    }

    @Test(arguments: [(688.9, 0), (633.1, 0), (633.0, 1), (661.0, 0), (106.0, 10)])
    func `a point maps to the row drawn there`(y: Double, index: Int) {
        #expect(layout.rowIndex(at: CGPoint(x: 100, y: y)) == index)
    }

    @Test func `points on the header or off screen hit no row`() {
        #expect(layout.rowIndex(at: CGPoint(x: 100, y: 689)) == nil)
        #expect(layout.rowIndex(at: CGPoint(x: 100, y: 800)) == nil)
        #expect(layout.rowIndex(at: CGPoint(x: 100, y: -1)) == nil)
    }

    @Test func `the bar sits on the safe area and ends the list`() {
        #expect(layout.footerFrame == CGRect(x: 0, y: 34, width: 390, height: 72))
        #expect(layout.listBottom == 106)
        #expect(layout.rowIndex(at: CGPoint(x: 100, y: 105.9)) == nil)
    }

    @Test(arguments: [375.0, 390, 440])
    func `the bar buttons are thumb sized and leave room between them`(width: Double) {
        let wide = BoardLayout(
            size: CGSize(width: width, height: 844), safeArea: SafeArea(), rowHeight: 56,
        )

        for button in [wide.shopButtonFrame, wide.trashFrame] {
            #expect(button.height >= 56)
            #expect(wide.footerFrame.contains(button))
        }
        #expect(wide.trashFrame.minX - wide.shopButtonFrame.maxX > 100)
    }

    @Test func `a height maps to a fraction of a row, clamped to the list`() {
        #expect(layout.rowPosition(atHeight: 661) == 0)
        #expect(layout.rowPosition(atHeight: 633) == 0.5)
        #expect(layout.rowPosition(atHeight: 800) < 0)
        #expect(layout.rowPosition(atHeight: 800) > -0.5)
        #expect(layout.rowPosition(atHeight: 0) == layout.rowPosition(atHeight: 107))
    }

    @Test func `a center always maps back to its own row`() {
        for index in 0 ..< 10 {
            #expect(layout.rowIndex(at: layout.rowCenter(at: index)) == index)
        }
    }
}
