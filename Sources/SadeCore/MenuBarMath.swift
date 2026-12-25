import CoreGraphics
import Foundation

/// Ayırıcının genişliği ve ilk yerleşim için saf hesaplar (test edilebilsin diye AppKit'ten ayrı).
///
/// Nasıl gizliyoruz: menü çubuğunda iki öğemiz var, `‹ ›` düğmesi ve onun solunda ince bir `|` ayırıcı.
/// Gizlerken ayırıcıyı genişletiyoruz; solundaki simgeler sığmayıp görünmez oluyor.
///
/// - macOS 26 ve öncesi: ayırıcı 10.000 pt yapılır, soldaki her şey ekranın dışına itilir.
/// - macOS 27: menü çubuğunu MenuBarAgent tek pencere olarak çiziyor. Penceresi (genişlik + 16 pt)
///   ekranın yarısına ulaşan öğe hiç gösterilmiyor; bu yüzden 10.000 pt'lik ayırıcı kendisi kayboluyor
///   ve soldaki simgeler geri geliyor. Ama ayırıcı, kalan boşluktan geniş ve ekranın yarısından darsa
///   macOS onu ve solundaki her şeyi « taşma düğmesinin içine katlıyor. Biz de genişliği bu aralıkta tutuyoruz.
public enum MenuBarMath {
    /// Açıkken ayırıcının genişliği.
    public static let expandedDividerLength: CGFloat = 12
    /// macOS 26 ve öncesindeki klasik genişlik.
    public static let classicCollapsedLength: CGFloat = 10_000
    /// macOS 27'de öğe penceresine eklenen kenar boşluğu ve güvenlik payı.
    static let itemPadding: CGFloat = 16
    static let safetyMargin: CGFloat = 24
    static let minimumCollapsedLength: CGFloat = 48

    /// macOS 27'de bir öğenin gösterilebileceği en büyük genişlik (penceresi ekranın yarısına ulaşmamalı).
    public static func maximumLength(screenWidth: CGFloat) -> CGFloat {
        (screenWidth / 2).rounded(.down) - itemPadding - safetyMargin
    }

    /// Gizlerken ayırıcıya verilecek genişlik.
    /// - Parameters:
    ///   - osMajor: macOS ana sürümü.
    ///   - screenWidth: menü çubuğunun bulunduğu ekranın genişliği.
    ///   - notchRightEdge: çentikli ekranlarda çentiğin sağ kenarı (ekranın solundan uzaklık); çentik yoksa `nil`.
    ///   - dividerRightEdge: ayırıcının sağ kenarı, yani `‹ ›` düğmesinin sol kenarı (ekranın solundan uzaklık).
    public static func collapsedLength(osMajor: Int, screenWidth: CGFloat, notchRightEdge: CGFloat?, dividerRightEdge: CGFloat) -> CGFloat {
        guard osMajor >= 27 else { return classicCollapsedLength }
        let maximum = maximumLength(screenWidth: screenWidth)
        guard let notch = notchRightEdge, notch > 0, notch < dividerRightEdge else { return maximum }
        // Çentikli ekranda simgeler çentiğin soluna geçemez: ayırıcının sağındaki
        // boşluktan biraz geniş olması, sığmayıp katlanması için yeter.
        let needed = dividerRightEdge - notch + safetyMargin
        return min(max(needed, minimumCollapsedLength), maximum)
    }

    /// Çentiksiz ekranda tek ayırıcı, önündeki uygulamanın menüleri kısaysa sığabilir.
    /// O durumda ayırıcının hemen soluna aynı genişlikte ikinci bir boşluk öğesi koyarız:
    /// ikisi birden hiçbir ekrana sığmaz, sığmayan da solundakilerle birlikte katlanır.
    public static func needsSpacer(osMajor: Int, notchRightEdge: CGFloat?) -> Bool {
        osMajor >= 27 && (notchRightEdge ?? 0) <= 0
    }

    // MARK: - İlk yerleşim

    static let positionPrefix = "NSStatusItem Preferred Position "

    /// İlk açılışta `‹ ›` düğmesini sistem simgelerinin (pil, Wi-Fi, Denetim Merkezi…) hemen soluna koymak için
    /// Denetim Merkezi'nin görünen öğelerinin sağ kenardan uzaklıklarının en büyüğünü döndürür.
    /// macOS öğeleri bu değere göre sıralar: biraz daha büyük bir değer, o öğenin hemen solu demek.
    /// - Parameter controlCenterPrefs: `com.apple.controlcenter` tercihleri.
    public static func systemItemsLeftEdge(controlCenterPrefs prefs: [String: Any]) -> Double? {
        var best: Double?
        for (key, value) in prefs where key.hasPrefix(positionPrefix) {
            let name = String(key.dropFirst(positionPrefix.count))
            guard let position = (value as? NSNumber)?.doubleValue else { continue }
            let visible = (prefs["NSStatusItem VisibleCC \(name)"] as? NSNumber)
                ?? (prefs["NSStatusItem Visible \(name)"] as? NSNumber)
            guard visible?.boolValue == true else { continue }
            best = max(best ?? position, position)
        }
        return best
    }

    /// Denetim Merkezi tercihleri okunamazsa kullanılacak değer (saat + Denetim Merkezi + Wi-Fi + pil kadar).
    public static let fallbackSystemItemsLeftEdge: Double = 260

    /// `‹ ›` düğmesi ve ayırıcı için ilk konumlar (sağ kenardan uzaklık).
    public static func initialPositions(systemItemsLeftEdge: Double?) -> (toggle: Double, divider: Double) {
        let base = systemItemsLeftEdge ?? fallbackSystemItemsLeftEdge
        return (base + 1, base + 2)
    }
}
