import AppKit

/// 菜单栏项的自绘内容：左侧固定图标 + 右侧可上下滚动的文字
///
/// 文字不用 CATextLayer。NSStatusBarWindow 是特殊窗口，它里面的子层会被提层渲染，
/// masksToBounds 和 CA 动画都不一定生效（实测：文字滑出时会画到菜单栏外面）。
/// 所以这里回到最原始的 draw(_:)：在 CoreGraphics 层裁剪 + 手动插值，行为确定。
final class StatusItemView: NSView {

    enum Layout {
        static let leadingPad: CGFloat = 7
        static let iconWidth: CGFloat = 11
        static let iconHeight: CGFloat = 18
        static let iconGap: CGFloat = 5
        static let trailingPad: CGFloat = 8
        static let textHeight: CGFloat = 15
        static let font = NSFont.systemFont(ofSize: 12, weight: .regular)
    }

    private let iconView = NSImageView()

    private var currentText = ""
    private var incomingText = ""
    /// 0 = 刚开始翻页，1 = 停在当前条
    private var progress: CGFloat = 1
    private var slideTimer: Timer?
    private var slideStart: CFTimeInterval = 0

    /// 单次翻页时长
    var duration: CFTimeInterval = 0.32

    var showsIcon: Bool = true {
        didSet {
            iconView.isHidden = !showsIcon
            needsLayout = true
        }
    }

    /// 文字在 flipped 坐标里绘制，y 向下
    override var isFlipped: Bool { true }

    static func width(for text: String, showIcon: Bool = true) -> CGFloat {
        let w = (text as NSString).size(withAttributes: [.font: Layout.font]).width
        let iconPart = showIcon ? (Layout.iconWidth + Layout.iconGap) : 0
        return ceil(Layout.leadingPad + iconPart + w + Layout.trailingPad)
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        iconView.image = IconFactory.menuBarFlame(height: Layout.iconHeight)
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.contentTintColor = textColor
        addSubview(iconView)
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit { slideTimer?.invalidate() }

    /// 点击要落到下面的按钮上，否则菜单弹不出来
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    private var textColor: NSColor {
        let isDark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return isDark ? .white : .black
    }

    private var textRect: NSRect {
        let h = bounds.height
        let x: CGFloat = showsIcon
            ? Layout.leadingPad + Layout.iconWidth + Layout.iconGap
            : Layout.leadingPad
        let w = max(0, bounds.width - x - Layout.trailingPad)
        let th = Layout.textHeight
        return NSRect(x: x, y: (h - th) / 2, width: w, height: th)
    }

    override func layout() {
        super.layout()
        let h = bounds.height
        if showsIcon {
            iconView.frame = NSRect(x: Layout.leadingPad,
                                    y: (h - Layout.iconHeight) / 2,
                                    width: Layout.iconWidth,
                                    height: Layout.iconHeight)
        } else {
            iconView.frame = .zero
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        iconView.contentTintColor = textColor
        needsDisplay = true
    }

    // MARK: - 文字

    private func attributed(_ text: String) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [
            .font: Layout.font,
            .foregroundColor: textColor
        ])
    }

    func setText(_ text: String, animated: Bool) {
        guard text != currentText else { return }

        if !animated || currentText.isEmpty {
            stopSlide()
            currentText = text
            incomingText = ""
            progress = 1
            needsDisplay = true
            return
        }

        // 上一轮还没走完就又切了：直接收尾
        if slideTimer != nil {
            stopSlide()
            currentText = incomingText
            incomingText = ""
            progress = 1
        }

        incomingText = text
        progress = 0
        slideStart = CACurrentMediaTime()
        needsDisplay = true

        let dur = max(0.05, duration)
        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] timer in
            guard let self = self else { timer.invalidate(); return }
            let raw = min(1.0, (CACurrentMediaTime() - self.slideStart) / dur)
            self.progress = CGFloat(self.easeInOut(raw))
            self.needsDisplay = true
            if raw >= 1.0 {
                timer.invalidate()
                self.slideTimer = nil
                self.currentText = self.incomingText
                self.incomingText = ""
                self.progress = 1
                self.needsDisplay = true
            }
        }
        RunLoop.main.add(t, forMode: .common)
        slideTimer = t
    }

    private func stopSlide() {
        slideTimer?.invalidate()
        slideTimer = nil
    }

    private func easeInOut(_ t: Double) -> Double {
        t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
    }

    // MARK: - 绘制

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let rect = textRect
        guard rect.width > 1, rect.height > 1 else { return }

        // 视图本身透明，不清掉上一帧的话旧文字会残留成残影
        if let ctx = NSGraphicsContext.current?.cgContext {
            ctx.clear(rect)
        }

        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect: rect).addClip()

        let h = rect.height
        if progress < 1, !incomingText.isEmpty {
            // 位移控制在视图高度内：菜单栏窗口不保证按 bounds 裁剪，
            // 移出边界会留下残影。小幅上浮 + 交叉淡出，观感仍是"往上翻"
            let oldY = -h * 0.18 * progress
            let newY = h * 0.18 * (1 - progress)
            drawText(currentText, offsetY: oldY, in: rect, alpha: 1 - progress)
            drawText(incomingText, offsetY: newY, in: rect, alpha: progress)
        } else {
            drawText(currentText, offsetY: 0, in: rect, alpha: 1)
        }

        NSGraphicsContext.restoreGraphicsState()
    }

    private func drawText(_ text: String, offsetY: CGFloat, in rect: NSRect, alpha: CGFloat) {
        guard !text.isEmpty, alpha > 0.02 else { return }
        let base = attributed(text)
        let attr = NSMutableAttributedString(attributedString: base)
        attr.addAttribute(.foregroundColor,
                          value: textColor.withAlphaComponent(alpha),
                          range: NSRange(location: 0, length: attr.length))
        let size = attr.size()
        let box = NSRect(x: rect.minX,
                         y: rect.minY + offsetY + (rect.height - size.height) / 2,
                         width: rect.width,
                         height: size.height)
        attr.draw(in: box)
    }
}
