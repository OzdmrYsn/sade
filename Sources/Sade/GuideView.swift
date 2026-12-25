import AppKit
import SwiftUI

/// `‹ ›` düğmesinin altında açılan kısa kullanım rehberi.
struct GuideView: View {
    let firstRun: Bool
    let warning: String?
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 46, height: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sade").font(.system(size: 17, weight: .semibold))
                    Text("Menü çubuğun sade kalsın.").font(.system(size: 12)).foregroundStyle(.secondary)
                }
            }

            if let warning {
                Label(warning, systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 11) {
                row(symbol: "chevron.left", "‹ ile gizli simgeleri göster, › ile yeniden gizle.")
                row(text: "|", "Çizginin solundaki simgeler gizlenir, sağındakiler hep görünür kalır.")
                row(symbol: "command", "Bir simgeyi ⌘ tuşuna basılı tutup sürükle: çizginin sağına koyarsan hep görünür, soluna koyarsan gizlenir.")
                row(symbol: "cursorarrow.click.2", "Ayarlar için ‹ › işaretine sağ tıkla.")
            }

            if firstRun {
                Text("Başlangıç olarak ‹ › işaretini saat, pil ve Wi-Fi gibi sistem simgelerinin yanına koydum; solunda kalanlar gizlenecek.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Spacer()
                Button("Anladım", action: onDone)
                    .keyboardShortcut(.defaultAction)
                    .controlSize(.large)
            }
        }
        .padding(18)
        .frame(width: 340)
    }

    private func row(symbol: String? = nil, text glyph: String? = nil, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.primary.opacity(0.07))
                if let symbol {
                    Image(systemName: symbol).font(.system(size: 11, weight: .semibold))
                } else if let glyph {
                    Text(glyph).font(.system(size: 13, weight: .medium))
                }
            }
            .frame(width: 24, height: 24)
            Text(text)
                .font(.system(size: 12))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 3)
        }
    }
}
