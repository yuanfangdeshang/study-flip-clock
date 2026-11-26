import AppKit
import QuartzCore

// MARK: - 字体

private func serifFont(_ size: CGFloat, bold: Bool = false) -> NSFont {
    let name = bold ? "TimesNewRomanPS-BoldMT" : "TimesNewRomanPSMT"
    if let f = NSFont(name: name, size: size) { return f }
    return NSFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular)
}

private func kaitiFont(_ size: CGFloat) -> NSFont {
    if let f = NSFont(name: "KaitiSC-Regular", size: size) { return f }
    if let f = NSFont(name: "STKaiti", size: size) { return f }
    return NSFont.systemFont(ofSize: size)
}

// MARK: - 色彩

private let creamColor = NSColor(calibratedRed: 0.95, green: 0.91, blue: 0.84, alpha: 1.0)
private let accentColor = NSColor(calibratedRed: 0.99, green: 0.82, blue: 0.62, alpha: 1.0)
private let dangerColor = NSColor(calibratedRed: 1.0, green: 0.44, blue: 0.40, alpha: 1.0)

enum ClockTone: Int {
    case bright
    case soft
    case dim
    case danger

    var digitColor: NSColor {
        switch self {
        case .bright: return creamColor
        case .soft: return creamColor.withAlphaComponent(0.80)
        case .dim: return creamColor.withAlphaComponent(0.42)
        case .danger: return dangerColor
        }
    }
}

// MARK: - 一位数字（只有白字在翻）

final class FlipDigit: NSView {
    private let label = NSTextField(labelWithString: "0")
    private let digitFont: NSFont
    private(set) var value: String = "0"
    private var tone: ClockTone = .bright
    private var isFlipping = false

    init(font: NSFont) {
        digitFont = font
        super.init(frame: .zero)
        label.wantsLayer = true
        label.alignment = .center
        label.isBezeled = false
        label.isEditable = false
        label.isSelectable = false
        label.drawsBackground = false
        addSubview(label)
        renderText(value)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        label.sizeToFit()
        let height = label.frame.height
        label.frame = NSRect(x: 0, y: (bounds.height - height) / 2,
                             width: bounds.width, height: height)
    }

    func setTone(_ newTone: ClockTone) {
        guard newTone != tone else { return }
        tone = newTone
        if !isFlipping { renderText(value) }
    }

    func setDigit(_ digit: String, animated: Bool) {
        if digit == value { return }
        value = digit

        guard animated, let layer = label.layer else {
            renderText(digit)
            return
        }

        isFlipping = true
        let half: TimeInterval = 0.055

        let flipAway = CABasicAnimation(keyPath: "transform")
        flipAway.fromValue = perspective(0)
        flipAway.toValue = perspective(.pi / 2)
        flipAway.duration = half
        flipAway.timingFunction = CAMediaTimingFunction(name: .easeIn)
        flipAway.fillMode = .forwards
        flipAway.isRemovedOnCompletion = false
        layer.add(flipAway, forKey: "flipAway")

        DispatchQueue.main.asyncAfter(deadline: .now() + half) { [weak self] in
            guard let self = self else { return }
            self.renderText(self.value)
            layer.removeAnimation(forKey: "flipAway")

            let flipBack = CABasicAnimation(keyPath: "transform")
            flipBack.fromValue = self.perspective(-.pi / 2)
            flipBack.toValue = CATransform3DIdentity
            flipBack.duration = half
            flipBack.timingFunction = CAMediaTimingFunction(name: .easeOut)
            layer.add(flipBack, forKey: "flipBack")
            self.isFlipping = false
        }
    }

    private func perspective(_ angle: CGFloat) -> CATransform3D {
        var transform = CATransform3DMakeRotation(angle, 1, 0, 0)
        transform.m34 = -1.0 / 260.0
        return transform
    }

    private func renderText(_ text: String) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: digitFont,
            .foregroundColor: tone.digitColor,
            .kern: 1.0
        ]
        label.attributedStringValue = NSAttributedString(string: text, attributes: attrs)
        needsLayout = true
    }
}

// MARK: - 冒号

final class ColonDots: NSView {
    private let topDot = NSView()
    private let bottomDot = NSView()
    private var tone: ClockTone = .bright

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        for dot in [topDot, bottomDot] {
            dot.wantsLayer = true
            addSubview(dot)
        }
        applyTone()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setTone(_ newTone: ClockTone) {
        guard newTone != tone else { return }
        tone = newTone
        applyTone()
    }

    private func applyTone() {
        let color: NSColor
        switch tone {
        case .bright: color = creamColor.withAlphaComponent(0.9)
        case .soft: color = creamColor.withAlphaComponent(0.7)
        case .dim: color = creamColor.withAlphaComponent(0.32)
        case .danger: color = dangerColor
        }
        topDot.layer?.backgroundColor = color.cgColor
        bottomDot.layer?.backgroundColor = color.cgColor
    }

    override func layout() {
        super.layout()
        let diameter: CGFloat = 4.5
        let centerX = bounds.midX - diameter / 2
        topDot.frame = NSRect(x: centerX, y: bounds.midY + 7, width: diameter, height: diameter)
        bottomDot.frame = NSRect(x: centerX, y: bounds.midY - 7 - diameter, width: diameter, height: diameter)
        topDot.layer?.cornerRadius = diameter / 2
        bottomDot.layer?.cornerRadius = diameter / 2
    }
}

// MARK: - 窗口

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { return true }
    override var canBecomeMain: Bool { return false }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { return true }
}

// MARK: - 表盘：只有四个大数字

final class ShadowHost: NSView {
    static let cardInset: CGFloat = 16
    static let cardCorner: CGFloat = 18

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.shadowColor = NSColor.black.cgColor
        layer?.shadowOpacity = 0.30
        layer?.shadowRadius = 15
        layer?.shadowOffset = CGSize(width: 0, height: -6)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        let rect = bounds.insetBy(dx: ShadowHost.cardInset, dy: ShadowHost.cardInset)
        layer?.shadowPath = CGPath(roundedRect: rect,
                                   cornerWidth: ShadowHost.cardCorner,
                                   cornerHeight: ShadowHost.cardCorner,
                                   transform: nil)
    }
}

final class WidgetView: NSView {
    private let backdrop = NSVisualEffectView()
    private let tint = NSView()
    private let sheenLayer = CAGradientLayer()
    private let bottomShadeLayer = CAGradientLayer()
    private let rimLayer = CAShapeLayer()
    private let bottomLine = CALayer()
    private let colon = ColonDots(frame: .zero)
    private var digits: [FlipDigit] = []
    private var layoutKey = ""

    var showsBackground = true {
        didSet { applyBackground() }
    }

    /// 0 通透 / 1 标准 / 2 厚实
    var glassLevel: Int = 1 {
        didSet { applyBackground() }
    }

    var onRightClick: ((NSEvent) -> Void)?
    var onDoubleClick: (() -> Void)?
    var onToggle: (() -> Void)?
    var onDragEnd: (() -> Void)?

    private var dragStartMouse: NSPoint?
    private var dragStartOrigin: NSPoint?

    override var isFlipped: Bool { return true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        build()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func build() {
        wantsLayer = true
        layer?.cornerRadius = 18
        layer?.masksToBounds = true

        backdrop.material = .underWindowBackground
        backdrop.blendingMode = .behindWindow
        backdrop.state = .active
        backdrop.frame = bounds
        backdrop.autoresizingMask = [.width, .height]
        addSubview(backdrop)

        tint.wantsLayer = true
        tint.frame = bounds
        tint.autoresizingMask = [.width, .height]
        addSubview(tint)

        // 顶部受光的高光膜
        sheenLayer.startPoint = CGPoint(x: 0.5, y: 1)
        sheenLayer.endPoint = CGPoint(x: 0.5, y: 0)
        sheenLayer.colors = [
            NSColor(calibratedWhite: 1.0, alpha: 0.20).cgColor,
            NSColor(calibratedWhite: 1.0, alpha: 0.045).cgColor,
            NSColor(calibratedWhite: 1.0, alpha: 0.0).cgColor
        ]
        sheenLayer.locations = [0, 0.16, 0.50]
        tint.layer?.addSublayer(sheenLayer)

        // 底部的内阴影，制造厚度与透视
        bottomShadeLayer.startPoint = CGPoint(x: 0.5, y: 0)
        bottomShadeLayer.endPoint = CGPoint(x: 0.5, y: 1)
        bottomShadeLayer.colors = [
            NSColor(calibratedWhite: 0.0, alpha: 0.26).cgColor,
            NSColor(calibratedWhite: 0.0, alpha: 0.0).cgColor
        ]
        bottomShadeLayer.locations = [0, 0.30]
        tint.layer?.addSublayer(bottomShadeLayer)

        // 一圈玻璃边缘
        rimLayer.fillColor = NSColor.clear.cgColor
        rimLayer.strokeColor = NSColor(calibratedWhite: 1.0, alpha: 0.22).cgColor
        rimLayer.lineWidth = 1
        tint.layer?.addSublayer(rimLayer)

        // 底边玻璃厚度的一道折射亮线
        bottomLine.backgroundColor = NSColor(calibratedWhite: 1.0, alpha: 0.16).cgColor
        bottomLine.cornerRadius = 0.5
        tint.layer?.addSublayer(bottomLine)

        addSubview(colon)
        applyBackground()
    }

    override func layout() {
        super.layout()
        let bounds = self.bounds
        sheenLayer.frame = bounds
        bottomShadeLayer.frame = bounds
        rimLayer.frame = bounds
        rimLayer.path = CGPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5),
                               cornerWidth: 17.5, cornerHeight: 17.5, transform: nil)
        bottomLine.frame = CGRect(x: 18, y: 6, width: max(0, bounds.width - 36), height: 1)
    }

    private func applyBackground() {
        backdrop.isHidden = !showsBackground
        tint.isHidden = !showsBackground
        sheenLayer.isHidden = !showsBackground
        bottomShadeLayer.isHidden = !showsBackground
        rimLayer.isHidden = !showsBackground
        bottomLine.isHidden = !showsBackground
        let blurAlpha: CGFloat
        let tintAlpha: CGFloat
        switch glassLevel {
        case 0: blurAlpha = 0.55; tintAlpha = 0.14
        case 2: blurAlpha = 0.97; tintAlpha = 0.40
        default: blurAlpha = 0.84; tintAlpha = 0.26
        }
        backdrop.alphaValue = blurAlpha
        tint.layer?.backgroundColor = NSColor(calibratedWhite: 0.03, alpha: tintAlpha).cgColor
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.borderWidth = 0
        window?.hasShadow = false
    }

    // MARK: 刷新

    func update(text: String, tone: ClockTone, animated: Bool, scale s: CGFloat) {
        let key = String(format: "%.2f", s)
        if key != layoutKey {
            rebuild(scale: s)
            layoutKey = key
        }

        let characters = Array(text)
        for (index, digit) in digits.enumerated() where index < characters.count {
            digit.setTone(tone)
            digit.setDigit(String(characters[index]), animated: animated)
        }
        colon.setTone(tone)

        let padX: CGFloat = 22 * s
        let padY: CGFloat = 14 * s
        let cellW: CGFloat = 36 * s
        let cellH: CGFloat = 58 * s
        let gap: CGFloat = 6 * s
        let colonW: CGFloat = 16 * s

        let contentWidth = padX * 2 + 4 * cellW + 4 * gap + colonW
        let contentHeight = padY * 2 + cellH

        var x = padX
        for (index, digit) in digits.enumerated() {
            if index == 2 {
                colon.frame = NSRect(x: x, y: padY + (cellH - 32 * s) / 2, width: colonW, height: 32 * s)
                x += colonW + gap
            }
            digit.frame = NSRect(x: x, y: padY, width: cellW, height: cellH)
            x += cellW + gap
        }

        guard let window = self.window else { return }
        var frame = window.frame
        self.frame.size = NSSize(width: ceil(contentWidth), height: ceil(contentHeight))

        let width = ceil(contentWidth) + ShadowHost.cardInset * 2
        let height = ceil(contentHeight) + ShadowHost.cardInset * 2
        if abs(frame.width - width) > 0.5 || abs(frame.height - height) > 0.5 {
            let top = frame.maxY
            frame.size = NSSize(width: width, height: height)
            frame.origin.y = top - height
            window.setFrame(frame, display: true)
        }
    }

    private func rebuild(scale s: CGFloat) {
        digits.forEach { $0.removeFromSuperview() }
        digits.removeAll()

        let font = serifFont(44 * s, bold: true)
        for _ in 0..<4 {
            let digit = FlipDigit(font: font)
            addSubview(digit)
            digits.append(digit)
        }
    }

    // MARK: 鼠标

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let container = superview else { return super.hitTest(point) }
        let local = convert(point, from: container)
        return bounds.contains(local) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        dragStartMouse = NSEvent.mouseLocation
        dragStartOrigin = window?.frame.origin
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = dragStartMouse,
              let origin = dragStartOrigin,
              let window = self.window else { return }
        let current = NSEvent.mouseLocation
        window.setFrameOrigin(NSPoint(x: origin.x + current.x - start.x,
                                      y: origin.y + current.y - start.y))
    }

    override func mouseUp(with event: NSEvent) {
        let start = dragStartMouse
        let current = NSEvent.mouseLocation
        dragStartMouse = nil
        dragStartOrigin = nil

        if event.clickCount >= 2 {
            onDoubleClick?()
            return
        }
        let moved = start.map { abs($0.x - current.x) > 1.5 || abs($0.y - current.y) > 1.5 } ?? false
        if moved {
            onDragEnd?()
        } else {
            onToggle?()
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        onRightClick?(event)
    }
}

// MARK: - 设定条

final class SettingsPanel: NSPanel {
    private let field = NSTextField()
    private let unitLabel = NSTextField(labelWithString: "分钟")
    private let captionLabel = NSTextField(labelWithString: "设定专注时长")
    private let startButton = NSButton()

    var onConfirm: ((Double) -> Void)?
    var onCancel: (() -> Void)?

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 248, height: 104),
                   styleMask: [.borderless], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        hidesOnDeactivate = true
        appearance = NSAppearance(named: .darkAqua)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        build()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var canBecomeKey: Bool { return true }
    override var canBecomeMain: Bool { return false }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            dismiss(cancelled: true)
            return
        }
        super.keyDown(with: event)
    }

    private func build() {
        let width: CGFloat = frame.width
        let height: CGFloat = frame.height

        let container = FlippedView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        container.wantsLayer = true
        container.layer?.cornerRadius = 15
        container.layer?.masksToBounds = true
        container.layer?.borderWidth = 1
        container.layer?.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.10).cgColor

        let blur = NSVisualEffectView(frame: container.bounds)
        blur.material = .hudWindow
        blur.blendingMode = .behindWindow
        blur.state = .active
        blur.autoresizingMask = [.width, .height]
        container.addSubview(blur)

        let tint = NSView(frame: container.bounds)
        tint.wantsLayer = true
        tint.layer?.backgroundColor = NSColor(calibratedRed: 0.05, green: 0.05, blue: 0.045, alpha: 0.84).cgColor
        tint.autoresizingMask = [.width, .height]
        container.addSubview(tint)

        captionLabel.attributedStringValue = NSAttributedString(string: "设定专注时长", attributes: [
            .font: kaitiFont(11),
            .foregroundColor: NSColor(calibratedWhite: 1.0, alpha: 0.42),
            .kern: 0.8
        ])
        captionLabel.frame = NSRect(x: 14, y: 9, width: 160, height: 16)
        container.addSubview(captionLabel)

        field.frame = NSRect(x: 14, y: 31, width: 62, height: 30)
        field.isBezeled = false
        field.drawsBackground = true
        field.backgroundColor = NSColor(calibratedWhite: 1.0, alpha: 0.10)
        field.textColor = creamColor
        field.font = serifFont(19, bold: true)
        field.alignment = .center
        field.focusRingType = .none
        field.wantsLayer = true
        field.layer?.cornerRadius = 6
        field.layer?.masksToBounds = true
        field.target = self
        field.action = #selector(confirm)
        container.addSubview(field)

        unitLabel.attributedStringValue = NSAttributedString(string: "分钟", attributes: [
            .font: kaitiFont(11),
            .foregroundColor: NSColor(calibratedWhite: 1.0, alpha: 0.55)
        ])
        unitLabel.frame = NSRect(x: 82, y: 40, width: 40, height: 16)
        container.addSubview(unitLabel)

        startButton.title = "开始"
        startButton.frame = NSRect(x: width - 14 - 54, y: 31, width: 54, height: 30)
        startButton.bezelStyle = .rounded
        startButton.controlSize = .small
        startButton.keyEquivalent = "\r"
        startButton.target = self
        startButton.action = #selector(confirm)
        container.addSubview(startButton)

        let presets = ["5", "10", "15", "25", "45", "60"]
        var x: CGFloat = 14
        for minutes in presets {
            let chip = NSButton(title: minutes, target: self, action: #selector(chipTapped(_:)))
            chip.bezelStyle = .rounded
            chip.controlSize = .small
            chip.font = kaitiFont(11)
            chip.frame = NSRect(x: x, y: 70, width: 35, height: 22)
            container.addSubview(chip)
            x += 38
        }

        contentView = container
    }

    func present(minutes: Int, anchor: NSRect) {
        field.stringValue = String(minutes)
        var origin = NSPoint(x: anchor.midX - frame.width / 2, y: anchor.minY - frame.height - 8)
        if let screen = NSScreen.screens.first(where: { $0.frame.intersects(anchor) }) ?? NSScreen.main {
            let visible = screen.visibleFrame
            origin.x = max(visible.minX + 8, min(origin.x, visible.maxX - frame.width - 8))
            origin.y = max(visible.minY + 8, min(origin.y, visible.maxY - frame.height - 8))
        }
        setFrameOrigin(origin)
        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
        makeFirstResponder(field)
        field.selectText(nil)
    }

    @objc private func chipTapped(_ sender: NSButton) {
        field.stringValue = sender.title
        field.selectText(nil)
    }

    @objc private func confirm() {
        guard let minutes = parse(field.stringValue) else {
            NSSound.beep()
            return
        }
        onConfirm?(minutes)
        dismiss(cancelled: false)
    }

    private func dismiss(cancelled: Bool) {
        orderOut(nil)
        if cancelled { onCancel?() }
    }

    private func parse(_ raw: String) -> Double? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "分钟", with: "")
            .replacingOccurrences(of: "分", with: "")
        guard let value = Double(text), value >= 1 else { return nil }
        return min(value, 60)
    }
}

// MARK: - 状态

enum TimerState {
    case idle
    case running
    case paused
    case finished
}

// MARK: - 应用

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let panel: FloatingPanel
    private let widget: WidgetView
    private var ticker: Timer?

    private var duration: TimeInterval = 25 * 60
    private var remaining: TimeInterval = 25 * 60
    private var endDate: Date?
    private var scale: CGFloat = 1.0
    private var state: TimerState = .idle
    private var pendingAutoStart = false
    private var backgroundOn = true
    private lazy var settings = SettingsPanel()

    private var isRunning: Bool { return endDate != nil }

    override init() {
        panel = FloatingPanel(contentRect: NSRect(x: 0, y: 0, width: 260, height: 118),
                              styleMask: [.borderless, .nonactivatingPanel],
                              backing: .buffered,
                              defer: false)
        widget = WidgetView(frame: NSRect(x: 0, y: 0, width: 228, height: 86))
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        loadConfig()
        applyLaunchArguments()

        panel.appearance = NSAppearance(named: .darkAqua)
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none
        let host = ShadowHost(frame: NSRect(x: 0, y: 0, width: 260, height: 118))
        widget.frame = NSRect(x: ShadowHost.cardInset, y: ShadowHost.cardInset, width: 228, height: 86)
        host.addSubview(widget)
        panel.contentView = host

        widget.showsBackground = backgroundOn

        widget.onRightClick = { [weak self] event in self?.showContextMenu(event) }
        widget.onDoubleClick = { [weak self] in self?.showSettings() }
        widget.onToggle = { [weak self] in self?.toggle() }
        widget.onDragEnd = { [weak self] in self?.savePosition() }

        settings.onConfirm = { [weak self] minutes in
            guard let self = self else { return }
            self.duration = min(3600, max(60, TimeInterval(minutes) * 60))
            self.remaining = self.duration
            self.endDate = nil
            self.state = .idle
            self.saveConfig()
            self.refresh()
            self.start()
        }

        refresh()

        if let saved = savedOrigin() {
            panel.setFrameOrigin(saved)
        } else if let visible = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: visible.midX - panel.frame.width / 2,
                                         y: visible.maxY - panel.frame.height - 28))
        }

        panel.orderFrontRegardless()

        if pendingAutoStart { start() }

        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.current.add(timer, forMode: .common)
        ticker = timer
    }

    func applicationWillTerminate(_ notification: Notification) {
        savePosition()
        ticker?.invalidate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    // MARK: 计时

    private func tick() {
        guard let end = endDate else { return }
        remaining = end.timeIntervalSinceNow
        if remaining <= 0 {
            remaining = 0
            finish()
            return
        }
        state = .running
        refresh()
    }

    private func start() {
        guard duration > 0 else { return }
        if remaining <= 0 || remaining > duration { remaining = duration }
        endDate = Date().addingTimeInterval(remaining)
        state = .running
        refresh()
    }

    private func pause() {
        if let end = endDate { remaining = max(0, end.timeIntervalSinceNow) }
        endDate = nil
        state = .paused
        refresh()
    }

    private func reset() {
        endDate = nil
        remaining = duration
        state = .idle
        refresh()
    }

    private func finish() {
        endDate = nil
        remaining = 0
        state = .finished
        refresh()
        playFinishSound()
        pulse()
    }

    private func toggle() {
        switch state {
        case .running: pause()
        case .finished:
            remaining = duration
            start()
        case .paused, .idle: start()
        }
    }

    private func refresh() {
        let text = timeText()
        let tone: ClockTone
        switch state {
        case .running: tone = .bright
        case .idle: tone = .soft
        case .paused: tone = .dim
        case .finished: tone = .danger
        }
        widget.update(text: text, tone: tone, animated: state == .running, scale: scale)
    }

    private func timeText() -> String {
        let seconds = Int(ceil(max(0, remaining)))
        let minutes = min(60, seconds / 60)
        let rest = seconds % 60
        return String(format: "%02d%02d", minutes, rest)
    }

    private func playFinishSound() {
        if let sound = NSSound(named: NSSound.Name("Glass")) {
            sound.play()
        } else {
            NSSound.beep()
        }
    }

    private func pulse() {
        panel.alphaValue = 1
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.22
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 0.35
        }, completionHandler: {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.5
                context.timingFunction = CAMediaTimingFunction(name: .easeIn)
                self.panel.animator().alphaValue = 1
            }, completionHandler: nil)
        })
    }

    /// 启动参数：--start 打开即开始；--minutes=25 指定时长（上限 60）
    private func applyLaunchArguments() {
        for argument in ProcessInfo.processInfo.arguments {
            if argument == "--start" {
                pendingAutoStart = true
            }
            if argument.hasPrefix("--minutes=") {
                let raw = argument.replacingOccurrences(of: "--minutes=", with: "")
                if let minutes = Double(raw) {
                    duration = min(3600, max(60, minutes * 60))
                    remaining = duration
                }
            }
        }
    }

    // MARK: 配置

    private func loadConfig() {
        let store = UserDefaults.standard
        let stored = store.double(forKey: "study.duration")
        if stored >= 60 {
            duration = min(3600, stored)
            remaining = duration
        }
        if store.object(forKey: "study.glass") != nil {
            widget.glassLevel = min(2, max(0, store.integer(forKey: "study.glass")))
        }
        let storedScale = store.double(forKey: "study.scale")
        if storedScale > 0 {
            scale = CGFloat(min(max(storedScale, 0.75), 1.4))
        }
        if store.object(forKey: "study.background") != nil {
            backgroundOn = store.bool(forKey: "study.background")
        }
    }

    private func saveConfig() {
        let store = UserDefaults.standard
        store.set(Double(duration), forKey: "study.duration")
        store.set(Double(scale), forKey: "study.scale")
        store.set(backgroundOn, forKey: "study.background")
    }

    private func savedOrigin() -> NSPoint? {
        let store = UserDefaults.standard
        guard store.object(forKey: "study.x") != nil, store.object(forKey: "study.y") != nil else { return nil }
        let point = NSPoint(x: store.double(forKey: "study.x"), y: store.double(forKey: "study.y"))
        let visibleSomewhere = NSScreen.screens.contains { $0.frame.contains(point) }
        return visibleSomewhere ? point : nil
    }

    private func savePosition() {
        let store = UserDefaults.standard
        store.set(Double(panel.frame.origin.x), forKey: "study.x")
        store.set(Double(panel.frame.origin.y), forKey: "study.y")
    }

    // MARK: 设定

    private func showSettings() {
        let minutes = max(1, Int(round(duration / 60)))
        settings.present(minutes: minutes, anchor: panel.frame)
    }

    // MARK: 菜单

    private func showContextMenu(_ event: NSEvent) {
        let menu = NSMenu()

        let toggleTitle = isRunning ? "暂停" : (state == .finished ? "再来一段" : "开始")
        let toggleItem = menu.addItem(withTitle: toggleTitle, action: #selector(toggleFromMenu), keyEquivalent: "")
        toggleItem.target = self

        let resetItem = menu.addItem(withTitle: "归零", action: #selector(resetFromMenu), keyEquivalent: "")
        resetItem.target = self

        menu.addItem(NSMenuItem.separator())

        let settingsItem = menu.addItem(withTitle: "设定时长…", action: #selector(openSettings), keyEquivalent: "")
        settingsItem.target = self

        let durationRoot = NSMenuItem(title: "快捷时长", action: nil, keyEquivalent: "")
        let durationMenu = NSMenu()
        let presets: [(String, Double)] = [("5 分钟", 5), ("10 分钟", 10), ("15 分钟", 15),
                                           ("25 分钟", 25), ("45 分钟", 45), ("60 分钟", 60)]
        for (name, minutes) in presets {
            let item = durationMenu.addItem(withTitle: name, action: #selector(setPresetDuration(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = NSNumber(value: minutes * 60)
            item.state = (abs(duration - minutes * 60) < 0.5) ? .on : .off
        }
        durationRoot.submenu = durationMenu
        menu.addItem(durationRoot)

        let backgroundItem = menu.addItem(withTitle: "显示底板", action: #selector(toggleBackground), keyEquivalent: "")
        backgroundItem.target = self
        backgroundItem.state = backgroundOn ? .on : .off

        let glassRoot = NSMenuItem(title: "玻璃浓度", action: nil, keyEquivalent: "")
        let glassMenu = NSMenu()
        let glassOptions: [(String, Int)] = [("通透（看得见背景）", 0), ("标准", 1), ("厚实", 2)]
        for (name, value) in glassOptions {
            let item = glassMenu.addItem(withTitle: name, action: #selector(setGlassLevel(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = NSNumber(value: value)
            item.state = (widget.glassLevel == value) ? .on : .off
        }
        glassRoot.submenu = glassMenu
        menu.addItem(glassRoot)

        let scaleRoot = NSMenuItem(title: "字号", action: nil, keyEquivalent: "")
        let scaleMenu = NSMenu()
        let options: [(String, CGFloat)] = [("小", 0.85), ("标准", 1.0), ("大", 1.15)]
        for (name, value) in options {
            let item = scaleMenu.addItem(withTitle: name, action: #selector(setScale(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = NSNumber(value: Double(value))
            item.state = (abs(scale - value) < 0.01) ? .on : .off
        }
        scaleRoot.submenu = scaleMenu
        menu.addItem(scaleRoot)

        let topItem = menu.addItem(withTitle: "回到屏幕顶部", action: #selector(moveToTop), keyEquivalent: "")
        topItem.target = self

        menu.addItem(NSMenuItem.separator())

        let quitItem = menu.addItem(withTitle: "退出", action: #selector(quitApp), keyEquivalent: "")
        quitItem.target = self

        NSMenu.popUpContextMenu(menu, with: event, for: widget)
    }

    @objc private func toggleFromMenu() { toggle() }

    @objc private func resetFromMenu() { reset() }

    @objc private func openSettings() { showSettings() }

    @objc private func toggleBackground() {
        backgroundOn.toggle()
        widget.showsBackground = backgroundOn
        saveConfig()
    }

    @objc private func setPresetDuration(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? NSNumber else { return }
        duration = min(3600, max(60, TimeInterval(value.doubleValue)))
        remaining = duration
        endDate = nil
        state = .idle
        saveConfig()
        refresh()
    }

    @objc private func setGlassLevel(_ sender: NSMenuItem) {
        guard let value = (sender.representedObject as? NSNumber)?.intValue else { return }
        widget.glassLevel = min(2, max(0, value))
        UserDefaults.standard.set(widget.glassLevel, forKey: "study.glass")
    }

    @objc private func setScale(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? NSNumber else { return }
        scale = CGFloat(value.doubleValue)
        saveConfig()
        refresh()
    }

    @objc private func moveToTop() {
        guard let visible = NSScreen.main?.visibleFrame else { return }
        panel.setFrameOrigin(NSPoint(x: visible.midX - panel.frame.width / 2,
                                     y: visible.maxY - panel.frame.height - 28))
        savePosition()
    }

    @objc private func quitApp() {
        savePosition()
        NSApp.terminate(nil)
    }
}

let application = NSApplication.shared
_ = application.setActivationPolicy(.accessory)
let delegate = AppDelegate()
application.delegate = delegate
application.run()
