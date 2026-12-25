import AppKit
import ServiceManagement
import SadeCore
import SwiftUI

/// Menü çubuğundaki iki öğeyi yönetir: `‹ ›` düğmesi ve solundaki `|` ayırıcı.
/// Ayırıcının solundaki simgeler gizlenir, sağındakiler hep görünür kalır.
@MainActor
final class MenuBarController: NSObject, NSMenuDelegate, NSPopoverDelegate {
    private enum Key {
        static let toggle = "SadeToggle"
        static let divider = "SadeDivider"
        static let onboarded = "onboarded"
        static let autoCollapse = "autoCollapseSeconds"
        static func position(_ name: String) -> String { "NSStatusItem Preferred Position \(name)" }
    }

    private let defaults = UserDefaults.standard
    private let osMajor = ProcessInfo.processInfo.operatingSystemVersion.majorVersion
    private var toggle: NSStatusItem!
    private var divider: NSStatusItem!
    private var popover: NSPopover?
    private var autoCollapseTimer: Timer?
    private(set) var isCollapsed = false

    /// Açıldıktan kaç saniye sonra kendiliğinden gizlensin (0: kapalı).
    private var autoCollapseSeconds: Int {
        get { defaults.object(forKey: Key.autoCollapse) as? Int ?? 10 }
        set { defaults.set(newValue, forKey: Key.autoCollapse) }
    }

    // MARK: - Başlangıç

    func start() {
        seedInitialPositionsIfNeeded()

        // Önce düğme, sonra ayırıcı: konum kaydı yoksa macOS yeni öğeyi sola koyar, ayırıcı düğmenin solunda kalır.
        toggle = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        toggle.autosaveName = Key.toggle
        divider = NSStatusBar.system.statusItem(withLength: MenuBarMath.expandedDividerLength)
        divider.autosaveName = Key.divider

        for button in [toggle.button, divider.button].compactMap({ $0 }) {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        divider.button?.image = Self.dividerImage
        divider.button?.setAccessibilityLabel("Sade ayırıcısı")
        divider.button?.toolTip = "Solundaki simgeler gizlenir"
        updateToggleAppearance()
        observeSystem()

        if defaults.bool(forKey: Key.onboarded) {
            after(0.6) { self.collapse() }
        } else {
            after(0.8) { self.showGuide(firstRun: true) }
        }
    }

    /// İlk açılışta `‹ ›` düğmesini ve ayırıcıyı sistem simgelerinin hemen soluna yerleştirir.
    /// Böylece üçüncü parti simgelerin hepsi gizlenecek tarafta başlar; kullanıcı istediğini ⌘ ile dışarı çıkarır.
    private func seedInitialPositionsIfNeeded() {
        guard defaults.object(forKey: Key.position(Key.toggle)) == nil else { return }
        let controlCenter = CFPreferencesCopyMultiple(nil, "com.apple.controlcenter" as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? [String: Any] ?? [:]
        let positions = MenuBarMath.initialPositions(systemItemsLeftEdge: MenuBarMath.systemItemsLeftEdge(controlCenterPrefs: controlCenter))
        defaults.set(positions.toggle, forKey: Key.position(Key.toggle))
        defaults.set(positions.divider, forKey: Key.position(Key.divider))
    }

    private func observeSystem() {
        let reapply: @Sendable (Notification) -> Void = { [weak self] _ in
            MainActor.assumeIsolated { self?.after(1.0) { self?.reapplyCollapsedLayout() } }
        }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main, using: reapply)
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main, using: reapply)
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main, using: reapply)
    }

    // MARK: - Göster / gizle

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let wantsMenu = event?.type == .rightMouseUp
            || event?.modifierFlags.contains(.control) == true
            || event?.modifierFlags.contains(.option) == true
        if wantsMenu {
            showMenu()
        } else {
            isCollapsed ? expand() : collapse()
        }
    }

    func collapse() {
        guard !isCollapsed else { return }
        if toggleIsInsideHiddenZone() {
            showGuide(warning: "‹ › işareti çizginin solunda kalmış; gizlersem kendisi de kaybolur. ⌘ tuşuna basılı tutup çizginin sağına sürükle.")
            return
        }
        isCollapsed = true
        cancelAutoCollapse()
        applyCollapsedLayout()
        updateToggleAppearance()
    }

    func expand() {
        guard isCollapsed else { return }
        isCollapsed = false
        divider.length = MenuBarMath.expandedDividerLength
        divider.button?.image = Self.dividerImage
        updateToggleAppearance()
        scheduleAutoCollapse()
    }

    private func reapplyCollapsedLayout() {
        guard isCollapsed else { return }
        applyCollapsedLayout()
    }

    /// Ayırıcıyı, solundaki simgeler gizlenecek kadar genişletir (bkz. `MenuBarMath`).
    private func applyCollapsedLayout() {
        let screen = toggle.button?.window?.screen ?? NSScreen.main
        let width = screen?.frame.width ?? 1440
        divider.button?.image = nil
        divider.length = MenuBarMath.collapsedLength(osMajor: osMajor, screenWidth: width)
    }

    /// Kullanıcı `‹ ›` düğmesini ayırıcının soluna taşıdıysa gizlemek düğmeyi de kaybettirir.
    private func toggleIsInsideHiddenZone() -> Bool {
        guard let toggleWindow = toggle.button?.window, let dividerWindow = divider.button?.window,
              toggleWindow.occlusionState.contains(.visible), dividerWindow.occlusionState.contains(.visible)
        else { return false }
        return toggleWindow.frame.midX < dividerWindow.frame.midX
    }

    private func updateToggleAppearance() {
        let symbol = isCollapsed ? "chevron.left" : "chevron.right"
        let label = isCollapsed ? "Gizli simgeleri göster" : "Simgeleri gizle"
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .semibold))
        image?.isTemplate = true
        toggle.button?.image = image
        toggle.button?.toolTip = "\(label) · ayarlar için sağ tıkla"
    }

    private static let dividerImage: NSImage = {
        let image = NSImage(size: NSSize(width: 4, height: 16), flipped: false) { _ in
            NSColor.black.withAlphaComponent(0.5).setFill()
            NSBezierPath(roundedRect: NSRect(x: 1.25, y: 1, width: 1.5, height: 14), xRadius: 0.75, yRadius: 0.75).fill()
            return true
        }
        image.isTemplate = true
        return image
    }()

    // MARK: - Kendiliğinden gizleme

    private func scheduleAutoCollapse(after seconds: TimeInterval? = nil) {
        cancelAutoCollapse()
        let delay = seconds ?? TimeInterval(autoCollapseSeconds)
        guard delay > 0, autoCollapseSeconds > 0 else { return }
        autoCollapseTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.autoCollapseFired() }
        }
    }

    private func cancelAutoCollapse() {
        autoCollapseTimer?.invalidate()
        autoCollapseTimer = nil
    }

    private func autoCollapseFired() {
        guard !isCollapsed else { return }
        // Kullanıcı simgeleri sürüklüyor, bir menü açık ya da rehber açıksa biraz bekle.
        if isPointerInMenuBar() || isAnyMenuOpen() || popover?.isShown == true {
            scheduleAutoCollapse(after: 3)
            return
        }
        collapse()
    }

    private func isPointerInMenuBar() -> Bool {
        let point = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(point, $0.frame, false) }) else { return false }
        let barHeight = max(NSStatusBar.system.thickness, screen.safeAreaInsets.top, screen.frame.maxY - screen.visibleFrame.maxY)
        return point.y >= screen.frame.maxY - barHeight - 2
    }

    private func isAnyMenuOpen() -> Bool {
        let menuLevel = Int(CGWindowLevelForKey(.popUpMenuWindow))
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains { ($0[kCGWindowLayer as String] as? Int) == menuLevel }
    }

    // MARK: - Menü

    private func showMenu() {
        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(.sectionHeader(title: "Sade"))
        menu.addItem(item(isCollapsed ? "Gizli simgeleri göster" : "Simgeleri gizle", #selector(toggleFromMenu)))
        menu.addItem(.separator())

        let autoItem = NSMenuItem(title: "Kendiliğinden gizle", action: nil, keyEquivalent: "")
        let autoMenu = NSMenu()
        for (seconds, title) in [(0, "Kapalı"), (5, "5 saniye sonra"), (10, "10 saniye sonra"), (30, "30 saniye sonra"), (60, "1 dakika sonra")] {
            let option = item(title, #selector(setAutoCollapse(_:)))
            option.tag = seconds
            option.state = seconds == autoCollapseSeconds ? .on : .off
            autoMenu.addItem(option)
        }
        autoItem.submenu = autoMenu
        menu.addItem(autoItem)

        let login = item("Girişte başlat", #selector(toggleLaunchAtLogin))
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(item("Nasıl kullanılır?", #selector(showGuideFromMenu)))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Sade'den Çık", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        toggle.menu = menu
        toggle.button?.performClick(nil)
    }

    nonisolated func menuDidClose(_ menu: NSMenu) {
        MainActor.assumeIsolated { toggle.menu = nil }
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func toggleFromMenu() {
        isCollapsed ? expand() : collapse()
    }

    @objc private func setAutoCollapse(_ sender: NSMenuItem) {
        autoCollapseSeconds = sender.tag
        if !isCollapsed { scheduleAutoCollapse() }
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch {
            NSApp.activate()
            let alert = NSAlert()
            alert.messageText = "Girişte başlatma ayarlanamadı"
            alert.informativeText = "\(error.localizedDescription)\n\nSade'yi Uygulamalar klasörüne taşıyıp yeniden dene."
            alert.runModal()
        }
    }

    @objc private func showGuideFromMenu() {
        showGuide()
    }

    // MARK: - Rehber

    func showGuide(firstRun: Bool = false, warning: String? = nil) {
        if isCollapsed { expand() }
        cancelAutoCollapse()
        popover?.close()
        guard let button = toggle.button else { return }
        let view = GuideView(firstRun: firstRun, warning: warning) { [weak self] in self?.guideDone() }
        let popover = NSPopover()
        popover.behavior = .transient
        popover.delegate = self
        popover.contentViewController = NSHostingController(rootView: view)
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        self.popover = popover
    }

    private func guideDone() {
        popover?.performClose(nil)
        after(0.25) { self.collapse() }
    }

    nonisolated func popoverDidClose(_ notification: Notification) {
        MainActor.assumeIsolated {
            defaults.set(true, forKey: Key.onboarded)
            popover = nil
            if !isCollapsed { scheduleAutoCollapse() }
        }
    }

    // MARK: - Yardımcı

    private func after(_ seconds: TimeInterval, _ work: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { MainActor.assumeIsolated(work) }
    }
}
