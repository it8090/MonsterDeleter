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
    var soundEnabled = UserDefaults.standard.object(forKey: "soundEnabled") as? Bool ?? true {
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
    private var statusItem: NSStatusItem?
    private var mainWindow: NSWindow?
    private var animationPanel: AnimationPanel?
    private var animationTask: Task<Void, Never>?
    private var picker: NSOpenPanel?
    private lazy var sceneMedia = Result { () throws -> SceneMedia in
        guard let resources = Bundle.main.resourceURL else { throw SceneMediaError.invalidResource("Media") }
        return try SceneMedia(directory: resources.appendingPathComponent("Media", isDirectory: true))
    }
    private var audio: SceneAudio?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()
        installMenu()
        if session.playback == nil { showMainWindow() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMainWindow()
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        receive(urls)
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if let playback = session.playback, !playback.canCancel, !playback.didMove { return .terminateCancel }
        return .terminateNow
    }

    @objc(stageFinderSelection:userData:error:)
    func stageFinderSelection(_ pasteboard: NSPasteboard, userData: String?,
                              error: AutoreleasingUnsafeMutablePointer<NSString?>?) {
        receive(FinderSelection.read(from: pasteboard), origin: .finder)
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
        guard session.playback == nil else { return }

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
                media: try? sceneMedia.get(),
                choose: { [weak self] in self?.chooseItem() },
                receive: { [weak self] in self?.receive($0) },
                clear: { [weak self] in self?.session.target = nil },
                confirm: { [weak self] in self?.aimFromDashboard() }
            ))
            window.center()
            mainWindow = window
        }
        mainWindow?.deminiaturize(nil)
        mainWindow?.makeKeyAndOrderFront(nil)
    }

    @objc private func chooseItem() {
        showMainWindow()
        guard session.playback == nil, picker == nil, let mainWindow else { return }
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

    private func receive(_ urls: [URL], origin: Playback.Origin = .dashboard) {
        guard session.playback == nil else {
            showMainWindow()
            return
        }

        picker?.cancel(nil)
        session.target = nil
        session.notice = nil
        do {
            let target = try TrashTarget(selection: urls)
            if case .finder = origin {
                beginAim(for: target, origin: origin)
                return
            }
            session.target = target
        } catch {
            session.notice = Notice(text: error.localizedDescription, succeeded: false)
        }
        showMainWindow()
    }

    private func aimFromDashboard() {
        guard let target = session.target, session.playback == nil else { return }
        beginAim(for: target, origin: .dashboard)
    }

    private func beginAim(for target: TrashTarget, origin: Playback.Origin) {
        let media: SceneMedia
        do {
            media = try sceneMedia.get()
            if audio == nil { audio = try SceneAudio(directory: media.directory) }
        } catch {
            session.target = nil
            session.notice = Notice(text: error.localizedDescription, succeeded: false)
            showMainWindow()
            return
        }

        let timing = SceneTiming(reducedMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
        session.target = nil
        session.playback = Playback(target: target, origin: origin, timing: timing, phase: .aiming(Self.uptime))
        mainWindow?.orderOut(nil)
        switch origin {
        case .finder:
            presentAim(media: media)
        case .dashboard:
            NSWorkspace.shared.activateFileViewerSelecting([target.url])
            animationTask = Task { [weak self] in
                guard await Self.wait(0.30) else { return }
                self?.presentAim(media: media)
            }
        }
    }

    private func presentAim(media: SceneMedia) {
        guard session.playback != nil else { return }
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main else {
            finish(Notice(text: "当前无法打开桌面演出，请重新选取项目。", succeeded: false))
            return
        }

        let panel = AnimationPanel(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        panel.level = .floating
        panel.isOpaque = false
        panel.hasShadow = false
        panel.backgroundColor = .clear
        panel.hidesOnDeactivate = true
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient]
        panel.onEscape = { [weak self] in self?.cancelScene() == true }
        panel.onAim = { [weak self] in self?.lockAim(at: $0) }
        let content = SceneHost(rootView: ImpactScene(session: session, media: media, confirm: { [weak self] in
            self?.startKick()
        }))
        content.isAiming = true
        panel.contentView = content
        animationPanel = panel

        session.playback?.phase = .aiming(Self.uptime)
        panel.setFrame(screen.frame, display: true)
        NSApp.activate()
        panel.makeKeyAndOrderFront(nil)
        SceneHost.reticle.set()
    }

    private func lockAim(at point: CGPoint) {
        guard let playback = session.playback, case .aiming = playback.phase else { return }
        animationPanel?.onAim = nil
        (animationPanel?.contentView as? SceneHost)?.isAiming = false
        let timing = playback.timing
        session.playback?.anchor = point
        session.playback?.phase = .entering(Self.uptime)

        animationTask = Task { [weak self] in
            guard await Self.wait(timing.fadeOut), let self else { return }
            if self.session.soundEnabled { self.audio?.startMusic() }
            guard await Self.wait(timing.walk) else { return }
            if self.session.soundEnabled { self.audio?.speak() }
            guard await Self.wait(timing.point) else { return }
            self.session.playback?.phase = .confirming
            self.animationTask = nil
        }
    }

    private func startKick() {
        guard let playback = session.playback, case .confirming = playback.phase else { return }
        let (target, timing) = (playback.target, playback.timing)
        let started = Self.uptime
        session.playback?.phase = .attacking(started)

        animationTask = Task { [weak self] in
            guard await Self.wait(timing.impact), let self else { return }
            self.session.playback?.impactAt = Self.uptime
            if self.session.soundEnabled { self.audio?.strike() }
            do {
                _ = try await Task.detached(priority: .userInitiated) { try target.moveToTrash() }.value
            } catch {
                self.finish(Notice(text: error.localizedDescription, succeeded: false))
                return
            }

            self.session.playback?.didMove = true
            guard await Self.wait(started + timing.exit - Self.uptime) else { return }
            self.finish(Notice(text: "已将「\(target.name)」移到废纸篓。", succeeded: true))
        }
    }

    private func cancelScene() -> Bool {
        guard let playback = session.playback, playback.canCancel else { return false }
        animationTask?.cancel()
        if case .dashboard = playback.origin { session.target = playback.target }
        finish(nil)
        return true
    }

    private func finish(_ notice: Notice?) {
        let origin = session.playback?.origin
        audio?.stop()
        session.playback = nil
        session.notice = notice
        NSCursor.arrow.set()
        animationPanel?.orderOut(nil)
        animationPanel = nil
        animationTask = nil
        if case .finder? = origin, notice?.succeeded != false {
            NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first?.activate(options: [])
        } else {
            showMainWindow()
        }
    }

    private static var uptime: Double { ProcessInfo.processInfo.systemUptime }

    private static func wait(_ duration: Double) async -> Bool {
        do {
            try await Task.sleep(for: .seconds(max(0, duration)))
            return !Task.isCancelled
        } catch {
            return false
        }
    }
}

@MainActor
private final class AnimationPanel: NSPanel {
    var onEscape: (() -> Bool)?
    var onAim: ((CGPoint) -> Void)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, event.keyCode == 53, onEscape?() == true { return }
        if event.type == .leftMouseDown, let onAim, let view = contentView {
            let point = view.convert(event.locationInWindow, from: nil)
            onAim(CGPoint(x: point.x, y: view.isFlipped ? point.y : view.bounds.height - point.y))
            return
        }
        super.sendEvent(event)
    }
}

@MainActor
private final class SceneHost: NSHostingView<ImpactScene> {
    var isAiming = false {
        didSet {
            window?.invalidateCursorRects(for: self)
            if !isAiming { NSCursor.arrow.set() }
        }
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        if isAiming { addCursorRect(bounds, cursor: Self.reticle) }
    }

    static let reticle: NSCursor = {
        let image = NSImage(size: NSSize(width: 40, height: 40), flipped: false) { _ in
            NSColor(red: 1, green: 0, blue: 0, alpha: 1).setStroke()
            let crosshair = NSBezierPath(ovalIn: NSRect(x: 8, y: 8, width: 24, height: 24))
            for (start, end) in [(CGPoint(x: 20, y: 0), CGPoint(x: 20, y: 16)),
                                 (CGPoint(x: 20, y: 24), CGPoint(x: 20, y: 40)),
                                 (CGPoint(x: 0, y: 20), CGPoint(x: 16, y: 20)),
                                 (CGPoint(x: 24, y: 20), CGPoint(x: 40, y: 20))] {
                crosshair.move(to: start)
                crosshair.line(to: end)
            }
            crosshair.lineWidth = 2
            crosshair.stroke()
            return true
        }
        return NSCursor(image: image, hotSpot: NSPoint(x: 20, y: 20))
    }()
}
