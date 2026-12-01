import AppKit
import Observation
import SwiftUI

@main
enum MonsterDeleterApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor @Observable
final class Session {
    var target: TrashTarget?
    var playback: Playback?
    var notice: Notice?
    var soundEnabled = UserDefaults.standard.bool(forKey: "soundEnabled") {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: "soundEnabled") }
    }
}

struct Notice {
    let text: String
    let succeeded: Bool

    var symbol: String { succeeded ? "checkmark.circle.fill" : "exclamationmark.circle" }
    var color: Color { succeeded ? Palette.mint : Palette.amber }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let session = Session()
    private let sound = ImpactSound()
    private var statusItem: NSStatusItem?
    private var mainWindow: NSWindow?
    private var animationPanel: AnimationPanel?
    private var animationTask: Task<Void, Never>?
    private var picker: NSOpenPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()
        installMenu()
        showMainWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMainWindow()
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        receive(urls)
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if case .moving? = session.playback?.phase { return .terminateCancel }
        return .terminateNow
    }

    @objc(stageFinderSelection:userData:error:)
    func stageFinderSelection(_ pasteboard: NSPasteboard, userData: String?,
                              error: AutoreleasingUnsafeMutablePointer<NSString?>?) {
        receive(FinderSelection.read(from: pasteboard))
    }

    private func installMenu() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let icon = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "MonsterDeleter")
        icon?.isTemplate = true
        item.button?.image = icon
        item.button?.toolTip = "MonsterDeleter"
        item.button?.setAccessibilityLabel("MonsterDeleter")

        let menu = NSMenu()
        menu.addItem(withTitle: "打开 MonsterDeleter", action: #selector(showMainWindow), keyEquivalent: "").target = self
        menu.addItem(withTitle: "选取文件或文件夹…", action: #selector(chooseItem), keyEquivalent: "o").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出 MonsterDeleter", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        statusItem = item
    }

    @objc private func showMainWindow() {
        NSApp.activate()
        if let animationPanel {
            animationPanel.makeKeyAndOrderFront(nil)
            return
        }

        if mainWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 500, height: 504),
                                  styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
            window.title = "MonsterDeleter"
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.backgroundColor = NSColor(srgbRed: 0.045, green: 0.105, blue: 0.133, alpha: 1)
            window.appearance = NSAppearance(named: .darkAqua)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: Dashboard(
                session: session,
                choose: { [weak self] in self?.chooseItem() },
                receive: { [weak self] in self?.receive($0) },
                clear: { [weak self] in self?.session.target = nil },
                confirm: { [weak self] in self?.startAnimation() }
            ))
            window.center()
            mainWindow = window
        }
        mainWindow?.deminiaturize(nil)
        mainWindow?.makeKeyAndOrderFront(nil)
    }

    @objc private func chooseItem() {
        showMainWindow()
        guard animationPanel == nil, picker == nil, let mainWindow else { return }
        let panel = NSOpenPanel()
        panel.title = "选取文件或文件夹"
        panel.prompt = "选取"
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.resolvesAliases = false
        picker = panel
        panel.beginSheetModal(for: mainWindow) { [weak self] response in
            guard let self else { return }
            let selected = self.picker?.urls ?? []
            self.picker = nil
            if response == .OK { self.receive(selected) }
        }
    }

    private func receive(_ urls: [URL]) {
        guard session.playback == nil else {
            showMainWindow()
            return
        }

        picker?.cancel(nil)
        session.target = nil
        session.notice = nil
        do {
            session.target = try TrashTarget(selection: urls)
        } catch {
            session.notice = Notice(text: error.localizedDescription, succeeded: false)
        }
        showMainWindow()
    }

    private func startAnimation() {
        guard session.playback == nil, let target = session.target else { return }
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main else {
            session.target = nil
            session.notice = Notice(text: "当前无法打开动画窗口，请重新选取项目。", succeeded: false)
            return
        }

        let playback = Playback(target: target, reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
        session.target = nil
        session.playback = playback

        let panel = AnimationPanel(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        panel.level = .floating
        panel.isOpaque = false
        panel.hasShadow = false
        panel.backgroundColor = .clear
        panel.hidesOnDeactivate = true
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient]
        panel.onEscape = { [weak self] in self?.cancelAnimation() == true }
        panel.contentView = NSHostingView(rootView: ImpactScene(session: session, cancel: { [weak self] in
            _ = self?.cancelAnimation()
        }))
        animationPanel = panel
        mainWindow?.orderOut(nil)
        panel.setFrame(screen.frame, display: true)
        panel.makeKeyAndOrderFront(nil)

        animationTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(playback.approachDuration)) } catch { return }
            guard let self, !Task.isCancelled else { return }
            self.session.playback?.phase = .moving

            do {
                _ = try await Task.detached(priority: .userInitiated) { try target.moveToTrash() }.value
            } catch {
                self.finishAnimation(with: Notice(text: error.localizedDescription, succeeded: false))
                return
            }

            if self.session.soundEnabled { self.sound.play() }
            self.session.playback?.phase = .moved(.now)
            try? await Task.sleep(for: .seconds(playback.outroDuration))
            self.finishAnimation(with: Notice(text: "已将「\(target.name)」移到废纸篓。", succeeded: true))
        }
    }

    private func cancelAnimation() -> Bool {
        guard let playback = session.playback, playback.canCancel else { return false }
        animationTask?.cancel()
        session.target = playback.target
        finishAnimation(with: nil)
        return true
    }

    private func finishAnimation(with notice: Notice?) {
        session.playback = nil
        session.notice = notice
        animationPanel?.orderOut(nil)
        animationPanel = nil
        animationTask = nil
        showMainWindow()
    }
}

@MainActor
private final class AnimationPanel: NSPanel {
    var onEscape: (() -> Bool)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, event.keyCode == 53, onEscape?() == true { return }
        super.sendEvent(event)
    }
}
