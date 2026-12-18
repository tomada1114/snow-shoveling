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

    @Test(arguments: [(688.9, 0), (633.1, 0), (633.0, 1), (661.0, 0), (0.0, 12)])
    func `a point maps to the row drawn there`(y: Double, index: Int) {
        #expect(layout.rowIndex(at: CGPoint(x: 100, y: y)) == index)
    }

    @Test func `points on the header or off screen hit no row`() {
        #expect(layout.rowIndex(at: CGPoint(x: 100, y: 689)) == nil)
        #expect(layout.rowIndex(at: CGPoint(x: 100, y: 800)) == nil)
        #expect(layout.rowIndex(at: CGPoint(x: 100, y: -1)) == nil)
    }

    @Test func `a center always maps back to its own row`() {
        for index in 0 ..< 12 {
            #expect(layout.rowIndex(at: layout.rowCenter(at: index)) == index)
        }
    }
}
