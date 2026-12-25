// Sade simgesini üretir: swift scripts/make-icon.swift <çıktı-klasörü>
// Çıktı: icon-1024.png (macOS ızgarasında, gölgeli) ve logo-512.png / logo-1200.png (kenar boşluksuz)
//
// Fikir: koyu bir menü çubuğu şeridi. Solda üç simge silikleşerek kayboluyor,
// ince bir çizgiden sonra yalnızca turuncu ‹ işareti kalıyor.
import AppKit
import CoreGraphics

let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

func draw(size: Int, inset: CGFloat, shadow: Bool) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    let cg = ctx.cgContext
    let s = CGFloat(size)
    let tile = CGRect(x: inset * s, y: inset * s, width: s * (1 - 2 * inset), height: s * (1 - 2 * inset))
    let t = tile.width
    let radius = t * 0.2237
    let shape = CGPath(roundedRect: tile, cornerWidth: radius, cornerHeight: radius, transform: nil)

    if shadow {
        cg.saveGState()
        cg.setShadow(offset: CGSize(width: 0, height: -s * 0.012), blur: s * 0.03, color: color(0x000000, 0.28))
        cg.addPath(shape)
        cg.setFillColor(color(0xEEEAE3))
        cg.fillPath()
        cg.restoreGState()
    }

    // Arka plan: sıcak beyazdan kuma
    cg.saveGState()
    cg.addPath(shape)
    cg.clip()
    let bg = CGGradient(colorsSpace: sRGB, colors: [color(0xFFFEFB), color(0xF3EFE8), color(0xE4DED3)] as CFArray, locations: [0, 0.55, 1])!
    cg.drawLinearGradient(bg, start: CGPoint(x: tile.midX, y: tile.maxY), end: CGPoint(x: tile.midX, y: tile.minY), options: [])

    // Menü çubuğu şeridi
    let bar = CGRect(x: tile.minX + t * 0.12, y: tile.midY - t * 0.13, width: t * 0.76, height: t * 0.26)
    let barPath = CGPath(roundedRect: bar, cornerWidth: bar.height / 2, cornerHeight: bar.height / 2, transform: nil)
    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -t * 0.018), blur: t * 0.045, color: color(0x3A2E1E, 0.30))
    cg.addPath(barPath)
    cg.setFillColor(color(0x24252B))
    cg.fillPath()
    cg.restoreGState()
    // Şeridin üstünde hafif parlama
    cg.saveGState()
    cg.addPath(barPath)
    cg.clip()
    let sheen = CGGradient(colorsSpace: sRGB, colors: [color(0xFFFFFF, 0.10), color(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
    cg.drawLinearGradient(sheen, start: CGPoint(x: bar.midX, y: bar.maxY), end: CGPoint(x: bar.midX, y: bar.midY), options: [])
    cg.restoreGState()

    // Solda silikleşen üç simge
    let dot = bar.height * 0.30
    let alphas: [CGFloat] = [0.16, 0.42, 0.82]
    for (i, a) in alphas.enumerated() {
        let cx = bar.minX + bar.height * 0.5 + CGFloat(i) * dot * 1.85
        let r = CGRect(x: cx - dot / 2, y: bar.midY - dot / 2, width: dot, height: dot)
        cg.addPath(CGPath(roundedRect: r, cornerWidth: dot * 0.32, cornerHeight: dot * 0.32, transform: nil))
        cg.setFillColor(color(0xFFFFFF, a))
        cg.fillPath()
    }

    // İnce ayırıcı çizgi
    let lineX = bar.minX + bar.width * 0.672
    cg.setLineCap(.round)
    cg.setLineWidth(t * 0.016)
    cg.setStrokeColor(color(0xFFFFFF, 0.45))
    cg.move(to: CGPoint(x: lineX, y: bar.midY - bar.height * 0.24))
    cg.addLine(to: CGPoint(x: lineX, y: bar.midY + bar.height * 0.24))
    cg.strokePath()

    // Turuncu ‹ işareti
    let cx = bar.minX + bar.width * 0.862
    let h = bar.height * 0.26
    let chevron = CGMutablePath()
    chevron.move(to: CGPoint(x: cx + h * 0.55, y: bar.midY + h))
    chevron.addLine(to: CGPoint(x: cx - h * 0.45, y: bar.midY))
    chevron.addLine(to: CGPoint(x: cx + h * 0.55, y: bar.midY - h))
    cg.setLineJoin(.round)
    cg.setLineWidth(t * 0.040)
    cg.setStrokeColor(color(0xFF6B3D))
    cg.addPath(chevron)
    cg.strokePath()

    // İnce iç kenar çizgisi
    cg.addPath(shape)
    cg.setLineWidth(s * 0.004)
    cg.setStrokeColor(color(0x000000, 0.06))
    cg.strokePath()
    cg.restoreGState()

    ctx.flushGraphics()
    return rep
}

func save(_ rep: NSBitmapImageRep, _ name: String) {
    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: out.appendingPathComponent(name))
}

// macOS simge ızgarası: 1024 tuvalde 824'lük döşeme (her kenarda ~%9,8 boşluk)
save(draw(size: 1024, inset: 0.0977, shadow: true), "icon-1024.png")
save(draw(size: 512, inset: 0.0, shadow: false), "logo-512.png")
save(draw(size: 1200, inset: 0.0, shadow: false), "logo-1200.png")
print("Simgeler yazıldı: \(out.path)")
