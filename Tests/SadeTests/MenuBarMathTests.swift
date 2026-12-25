import SadeCore
import XCTest

final class MenuBarMathTests: XCTestCase {
    func testClassicLengthBeforeMacOS27() {
        XCTAssertEqual(MenuBarMath.collapsedLength(osMajor: 26, screenWidth: 1512), 10_000)
        XCTAssertEqual(MenuBarMath.collapsedLength(osMajor: 14, screenWidth: 2560), 10_000)
    }

    /// 14 inç MacBook Pro (1512 pt) üzerinde ölçülen: 480 pt'de « çıktı, 520–739 pt arasında simgeler
    /// « olmadan kayboldu, 745 pt'de ayırıcı düştü ve simgeler geri geldi.
    func testMeasuredWindowOnFourteenInchMacBookPro() {
        let length = MenuBarMath.collapsedLength(osMajor: 27, screenWidth: 1512)
        XCTAssertEqual(length, 716)
        XCTAssertGreaterThanOrEqual(length, 520)
        XCTAssertLessThanOrEqual(length, 739)
    }

    /// Ayırıcının penceresi (genişlik + 16 pt) ekranın yarısına ulaşırsa macOS 27 onu hiç göstermez.
    /// Çentikli ekranlarda da çentiğin solundaki alandan (yaklaşık yarım ekran - 92 pt) geniş olmalı ki « içine sığmasın.
    func testStaysBetweenNotchAreaAndHalfTheScreen() {
        for width in [1280.0, 1440, 1512, 1728, 1800, 2560, 3840] {
            let length = MenuBarMath.collapsedLength(osMajor: 27, screenWidth: width)
            XCTAssertLessThan(length + 16, width / 2, "\(width)")
            XCTAssertGreaterThan(length, width / 2 - 92, "\(width)")
        }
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
