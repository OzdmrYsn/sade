<p align="center">
  <img src="docs/assets/sade-icon-256.png" width="112" alt="Sade simgesi">
</p>

<h1 align="center">Sade</h1>

<p align="center">
  <b>Menü çubuğun sade kalsın.</b><br>
  Sağ üstteki simge kalabalığını tek tıkla gizleyen, Dock'ta görünmeyen minicik bir menü çubuğu uygulaması.
</p>

<p align="center">
  <a href="https://github.com/OzdmrYsn/sade/releases/latest/download/Sade.dmg"><b>Sade.dmg'yi indir</b></a> ·
  <a href="#kurulum">Kurulum</a> ·
  <a href="#nasıl-çalışıyor">Nasıl çalışıyor?</a> ·
  <a href="#english">English</a>
</p>

<p align="center">
  <img alt="macOS 14 ve sonrası" src="https://img.shields.io/badge/macOS-14%2B-24252b">
  <img alt="macOS 27 uyumlu" src="https://img.shields.io/badge/macOS%2027-uyumlu-ff6b3d">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-24252b">
  <a href="LICENSE"><img alt="MIT lisansı" src="https://img.shields.io/badge/lisans-MIT-24252b"></a>
</p>

## Ne yapar?

Menü çubuğuna iki şey ekler: bir `‹ ›` düğmesi ve onun solunda ince bir `|` çizgisi.

- **Tıkla:** `‹` gizli simgeleri gösterir, `›` yeniden gizler.
- **Çizginin solundakiler gizlenir**, sağındakiler hep görünür kalır.
- **Bir simgeyi ⌘ tuşuna basılı tutup sürükle:** çizginin sağına koyarsan hep görünür, soluna koyarsan gizlenir.
- **Sağ tık** (ya da ⌥/⌃ tık): ayarlar. Kendiliğinden gizleme süresi (kapalı, 5, 10, 30 sn, 1 dk), girişte başlatma, rehber, çıkış.

İlk açılışta `‹ ›` düğmesini saat, pil ve Wi-Fi gibi sistem simgelerinin hemen soluna koyar. Böylece diğer uygulamaların simgeleri baştan gizlenecek tarafta olur, sen de görünür kalmasını istediklerini dışarı çıkarırsın. Açtıktan sonra varsayılan olarak 10 saniyede kendiliğinden gizlenir. İmleç menü çubuğundayken ya da bir menü açıkken bekler, simgeleri sürüklerken araya girmez.

<p align="center">
  <img src="docs/assets/guide.png" width="340" alt="Sade'nin ilk açılıştaki rehberi">
</p>

Dock'ta ve ⌘⇥ listesinde görünmez (`LSUIElement`). Hiçbir izin istemez: ekranını okumaz, Erişilebilirlik izni gerekmez.

## Kurulum

1. [Sade.dmg](https://github.com/OzdmrYsn/sade/releases/latest/download/Sade.dmg)'yi indir, aç ve Sade'yi **Uygulamalar** klasörüne sürükle.
2. Sade, Apple'ın geliştirici imzası ve onayı (notarization) olmadan dağıtılıyor. macOS ilk açılışta uyarırsa Sade'ye **sağ tıkla → Aç**, ya da **Sistem Ayarları → Gizlilik ve Güvenlik → Yine de Aç**.
3. Mac açıldığında kendiliğinden başlaması için `‹ ›` işaretine sağ tıklayıp **Girişte başlat**'ı seç.

### Kaynaktan derleme

Xcode 16 ya da sonrası (Swift 6) gerekir.

```bash
git clone https://github.com/OzdmrYsn/sade.git
cd sade
./scripts/build-app.sh --install   # ~/Applications/Sade.app olarak kurar ve açar
./scripts/build-app.sh --dmg       # build/Sade.dmg
swift test                         # hesapların testleri
```

Paket yerelde ad-hoc imzalanır.

## Nasıl çalışıyor?

Gizlerken `|` çizgisini genişletir. Solundaki simgeler sığmaz ve görünmez olur.

- **macOS 26 ve öncesi:** çizgi 10.000 pt yapılır, soldaki her şey ekranın dışına itilir (Hidden Bar'ın da kullandığı klasik yol).
- **macOS 27:** menü çubuğunu artık `MenuBarAgent` tek pencere olarak çiziyor ve sığmayan simgeleri soldaki `«` taşma düğmesine katlıyor. 14 inç MacBook Pro'da (1512 pt, çentikli) ölçtüklerim:

  | Çizgi genişliği | Sonuç |
  |---|---|
  | 300–480 pt | Çizgi ve solundakiler `«` içine katlanır. `«` açılınca geniş çizgi de boşluk olarak görünür, şerit ekranın soluna kadar uzar. |
  | **520–739 pt** | **Çizgi ve solundakiler tamamen kaybolur, `«` hiç çıkmaz.** |
  | 745 pt ve üstü | Penceresi ekranın yarısına ulaşan öğeyi macOS hiç göstermez: çizgi kendisi düşer, simgeler geri gelir. |

  Sade çizgiyi **ekranın yarısının 40 pt altında** tutar (1512 pt'lik ekranda 716 pt). Bu genişlik çentiğin solundaki alandan büyük, ekranın yarısından küçük olduğu için çizgi `«` içine sığmaz ve macOS onu da solundakileri de göstermekten vazgeçer. Sade açıkken menü çubuğu yine de doluysa macOS sığmayanlar için kendi `«` düğmesini gösterir. Çizgi o sırada ince olduğu için bu `«` kısa açılır ve sağda kalır.

  Çentiksiz harici ekranlarda bu davranış denenmedi. Orada `«` görünebilir.

Hesaplar `Sources/SadeCore/MenuBarMath.swift` dosyasında, testleri `Tests/SadeTests` altında (`swift test`).

## Proje

```
Sources/Sade/         uygulama: menü çubuğu öğeleri, ayarlar menüsü, rehber
Sources/SadeCore/     çizgi genişliği ve ilk yerleşim hesapları
Tests/SadeTests/      hesapların testleri
scripts/build-app.sh  .app / DMG paketleme
scripts/make-icon.swift  simgeyi koddan çizer
```

## English

**Sade** (Turkish for “plain, simple”) is a tiny, free, open-source macOS menu bar app that tidies up the crowded right side of your menu bar. It adds a `‹ ›` button and a thin `|` divider: click `‹` to reveal the icons left of the divider, `›` to hide them again. ⌘-drag any icon to the right of the divider to keep it always visible. It hides itself again after a few seconds (configurable), stays out of the Dock, and asks for no permissions.

It works on **macOS 27**, where the menu bar is drawn by `MenuBarAgent` as a single window and the classic 10,000 pt divider trick no longer works: an item whose window reaches half the screen width is dropped, and narrower dividers just get folded into the system's `«` overflow button. Sade keeps the divider 40 pt under half the screen width. On a notched MacBook this hides everything to its left without any `«` button appearing (measured on a 14″ MacBook Pro: 520–739 pt hides cleanly, 300–480 pt folds into `«`, 745 pt is dropped). On macOS 14–26 it uses the classic 10,000 pt divider. Not yet tested on external displays without a notch.

The interface is in Turkish. Requires macOS 14 or later; universal binary. [Download Sade.dmg](https://github.com/OzdmrYsn/sade/releases/latest/download/Sade.dmg) (not notarized: right-click → Open on first launch) or build with `./scripts/build-app.sh --install`.

## Lisans

MIT. Bkz. [LICENSE](LICENSE).
