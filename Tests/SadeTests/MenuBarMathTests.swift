import SadeCore
import XCTest

final class MenuBarMathTests: XCTestCase {
    func testClassicLengthBeforeMacOS27() {
        XCTAssertEqual(MenuBarMath.collapsedLength(osMajor: 26, screenWidth: 1512, notchRightEdge: 848.5, dividerRightEdge: 1124), 10_000)
        XCTAssertEqual(MenuBarMath.collapsedLength(osMajor: 14, screenWidth: 2560, notchRightEdge: nil, dividerRightEdge: 2200), 10_000)
    }

    /// 14 inç MacBook Pro'da ölçülen değerler: ayırıcının sağ kenarı 1124, çentik 848,5'te bitiyor.
    /// 200 pt'de ayırıcı sığıyordu, 300 pt'de katlandı.
    func testNotchedScreenUsesSpaceRightOfNotchPlusMargin() {
        let length = MenuBarMath.collapsedLength(osMajor: 27, screenWidth: 1512, notchRightEdge: 848.5, dividerRightEdge: 1124)
        XCTAssertEqual(length, 1124 - 848.5 + 24)
        XCTAssertGreaterThan(length, 1124 - 848.5)
        XCTAssertLessThan(length + 16, 1512 / 2)
    }

    func testNeverReachesHalfTheScreen() {
        for width in [1280.0, 1512, 1728, 1800, 2560, 3840] {
            let length = MenuBarMath.collapsedLength(osMajor: 27, screenWidth: width, notchRightEdge: nil, dividerRightEdge: width - 200)
            XCTAssertLessThan(length + 16, width / 2, "\(width)")
            let notched = MenuBarMath.collapsedLength(osMajor: 27, screenWidth: width, notchRightEdge: width / 2 + 90, dividerRightEdge: width - 10)
            XCTAssertLessThan(notched + 16, width / 2, "\(width)")
        }
    }

    func testDividerRightNextToNotchStillGetsAMinimum() {
        let length = MenuBarMath.collapsedLength(osMajor: 27, screenWidth: 1512, notchRightEdge: 848.5, dividerRightEdge: 850)
        XCTAssertEqual(length, 48)
    }

    func testSpacerOnlyOnScreensWithoutNotch() {
        XCTAssertTrue(MenuBarMath.needsSpacer(osMajor: 27, notchRightEdge: nil))
        XCTAssertFalse(MenuBarMath.needsSpacer(osMajor: 27, notchRightEdge: 848.5))
        XCTAssertFalse(MenuBarMath.needsSpacer(osMajor: 26, notchRightEdge: nil))
    }

    /// Bu Mac'teki gerçek `com.apple.controlcenter` değerleri: görünen en soldaki sistem öğesi pil (266).
    func testSystemItemsLeftEdgeUsesVisibleItemsOnly() {
        let prefs: [String: Any] = [
            "NSStatusItem Preferred Position Battery": 266,
            "NSStatusItem Preferred Position BentoBox": 194,
            "NSStatusItem Preferred Position BentoBox-0": 225,
            "NSStatusItem Preferred Position Sound": 345,
            "NSStatusItem Preferred Position Timer": 346,
            "NSStatusItem Preferred Position WiFi": 228,
            "NSStatusItem Visible BentoBox": 1,
            "NSStatusItem Visible Sound": 0,
            "NSStatusItem Visible Timer": 0,
            "NSStatusItem VisibleCC Battery": 1,
            "NSStatusItem VisibleCC BentoBox-0": 1,
            "NSStatusItem VisibleCC Clock": 1,
            "NSStatusItem VisibleCC WiFi": 1,
        ]
        XCTAssertEqual(MenuBarMath.systemItemsLeftEdge(controlCenterPrefs: prefs), 266)
        let positions = MenuBarMath.initialPositions(systemItemsLeftEdge: 266)
        XCTAssertEqual(positions.toggle, 267)
        XCTAssertEqual(positions.divider, 268)
    }

    func testFallbackWhenControlCenterPrefsAreMissing() {
        XCTAssertNil(MenuBarMath.systemItemsLeftEdge(controlCenterPrefs: [:]))
        let positions = MenuBarMath.initialPositions(systemItemsLeftEdge: nil)
        XCTAssertEqual(positions.toggle, MenuBarMath.fallbackSystemItemsLeftEdge + 1)
        XCTAssertLessThan(positions.toggle, positions.divider)
    }
}
