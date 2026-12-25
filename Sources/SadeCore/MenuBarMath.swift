import CoreGraphics
import Foundation

/// Ayırıcının genişliği ve ilk yerleşim için saf hesaplar (test edilebilsin diye AppKit'ten ayrı).
///
/// Nasıl gizliyoruz: menü çubuğunda iki öğemiz var, `‹ ›` düğmesi ve onun solunda ince bir `|` ayırıcı.
/// Gizlerken ayırıcıyı genişletiyoruz; solundaki simgeler sığmayıp görünmez oluyor.
///
/// - macOS 26 ve öncesi: ayırıcı 10.000 pt yapılır, soldaki her şey ekranın dışına itilir.
/// - macOS 27: menü çubuğunu MenuBarAgent tek pencere olarak çiziyor ve sığmayan simgeleri « taşma
///   düğmesine katlıyor. 14 inç MacBook Pro'da (1512 pt, çentikli) Chrome öndeyken ölçülen:
///   - penceresi (genişlik + 16 pt) ekranın yarısına ulaşan öğe hiç gösterilmiyor: 745 pt'lik ayırıcı
///     kendisi kayboluyor, soldaki simgeler geri geliyor;
///   - 300–480 pt: ayırıcı ve solundaki simgeler « içine katlanıyor; « açılınca o geniş ayırıcı da
///     şeridin içinde boşluk olarak görünüyor ve şerit ekranın soluna kadar uzuyor;
///   - 520–739 pt: ayırıcı ve solundaki simgeler tamamen kayboluyor, « hiç çıkmıyor.
///   Çentiğin solundaki alandan geniş ama ekranın yarısından dar bir ayırıcı « içine sığmadığı için
///   macOS onu ve solundakileri göstermekten vazgeçiyor. Biz de genişliği ekranın yarısının hemen altında tutuyoruz.
public enum MenuBarMath {
    /// Açıkken ayırıcının genişliği.
    public static let expandedDividerLength: CGFloat = 12
    /// macOS 26 ve öncesindeki klasik genişlik.
    public static let classicCollapsedLength: CGFloat = 10_000
    /// macOS 27'de öğe penceresine eklenen kenar boşluğu ve güvenlik payı.
    static let itemPadding: CGFloat = 16
    static let safetyMargin: CGFloat = 24

    /// macOS 27'de bir öğenin gösterilebileceği en büyük genişlik (penceresi ekranın yarısına ulaşmamalı).
    public static func maximumLength(screenWidth: CGFloat) -> CGFloat {
        (screenWidth / 2).rounded(.down) - itemPadding - safetyMargin
    }

    /// Gizlerken ayırıcıya verilecek genişlik.
    /// - Parameters:
    ///   - osMajor: macOS ana sürümü.
    ///   - screenWidth: menü çubuğunun bulunduğu ekranın genişliği.
    public static func collapsedLength(osMajor: Int, screenWidth: CGFloat) -> CGFloat {
        osMajor >= 27 ? maximumLength(screenWidth: screenWidth) : classicCollapsedLength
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
