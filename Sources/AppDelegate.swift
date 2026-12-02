import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {

    private var statusItem: NSStatusItem!
    private let itemView = StatusItemView(frame: .zero)
    private let prefs = Prefs.shared

    private var items: [HotItem] = []
    private var index = 0
    private var paused = false
    private var isRefreshing = false
    private var lastUpdate: Date?
    private var lastError: String?

    private var rotateTimer: Timer?
    private var refreshTimer: Timer?

    // MARK: - 生命周期

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()

        // 先用本地缓存秒出内容，再后台刷新
        items = prefs.cachedItems
        lastUpdate = prefs.cachedDate
        itemView.showsIcon = prefs.showIcon
        renderTitle(animated: false)

        scheduleRotate()
        scheduleRefresh()
        refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        rotateTimer?.invalidate()
        refreshTimer?.invalidate()
    }

    // MARK: - 状态栏

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        // 让系统记住这个图标的位置，空间紧张时不容易被挤到刘海左侧
        statusItem.autosaveName = "WeiboHotStatusItem"
        if let b = statusItem.button {
            b.title = ""
            itemView.frame = b.bounds
            itemView.autoresizingMask = [.width, .height]
            b.addSubview(itemView)
        }
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
        applyWidth(for: "热搜 加载中")
    }

    /// 宽度按文字实际长度收缩，尽量少占菜单栏位
    private func applyWidth(for text: String) {
        let w = StatusItemView.width(for: text, showIcon: itemView.showsIcon)
        statusItem.length = max(72, min(w, 330))
        // statusItem 的按钮 frame 由系统异步调整，这里先手动同步一次，
        // 保证翻页动画开始时裁剪区已经是新宽度
        if let b = statusItem.button {
            itemView.frame = NSRect(x: 0, y: 0, width: statusItem.length, height: b.bounds.height)
            itemView.layout()
        }
    }

    /// animated = false 用于启动首次落位，避免刚出现就滚一下
    private func renderTitle(animated: Bool = true) {
        if items.isEmpty {
            let t = isRefreshing ? "热搜 加载中" : "热搜 无数据"
            applyWidth(for: t)
            itemView.setText(t, animated: animated)
            return
        }

        let i = min(max(index, 0), items.count - 1)
        let item = items[i]

        var text = item.word
        let limit = prefs.maxChars
        if limit > 0 && text.count > limit {
            text = String(text.prefix(limit)) + "…"
        }

        let title = "\(i + 1).\(text)"
        applyWidth(for: title)
        itemView.setText(title, animated: animated)
    }

    // MARK: - 定时器

    private func scheduleRotate() {
        rotateTimer?.invalidate()
        rotateTimer = nil
        guard !paused else { return }
        // 用 default mode：菜单打开（eventTracking）时自动停住，不闪动
        let t = Timer(timeInterval: prefs.rotateInterval, repeats: true) { [weak self] _ in
            self?.advance()
        }
        RunLoop.main.add(t, forMode: .default)
        rotateTimer = t
    }

    private func scheduleRefresh() {
        refreshTimer?.invalidate()
        let t = Timer(timeInterval: prefs.refreshInterval, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        RunLoop.main.add(t, forMode: .default)
        refreshTimer = t
    }

    private func advance() {
        guard !items.isEmpty else { return }
        index = (index + 1) % items.count
        renderTitle()
    }

    // MARK: - 数据

    private func refresh() {
        guard !isRefreshing else { return }
        isRefreshing = true

        HotSearchService.shared.fetch { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isRefreshing = false

                switch result {
                case .success(let list):
                    self.lastError = nil
                    self.apply(list)
                    self.prefs.cachedItems = list
                    self.prefs.cachedDate = Date()
                    self.lastUpdate = Date()
                case .failure(let err):
                    self.lastError = err.localizedDescription
                }
                self.renderTitle()
            }
        }
    }

    /// 刷新后尽量停在原来那条，避免用户正看着就被换掉
    private func apply(_ list: [HotItem]) {
        let currentWord = items.indices.contains(index) ? items[index].word : nil
        items = list
        if let w = currentWord, let ni = list.firstIndex(where: { $0.word == w }) {
            index = ni
        } else {
            index = 0
        }
    }

    // MARK: - 菜单

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        // 头部信息
        let head = NSMenuItem(title: headerText(), action: nil, keyEquivalent: "")
        head.isEnabled = false
        menu.addItem(head)
        menu.addItem(.separator())

        // 热搜列表
        if items.isEmpty {
            let empty = NSMenuItem(title: isRefreshing ? "正在获取热搜…" : "暂无数据，可点「立即刷新」重试",
                                   action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        } else {
            let n = min(prefs.menuCount, items.count)
            for i in 0..<n {
                menu.addItem(listMenuItem(items[i], displayIndex: i + 1))
            }
            if items.count > n {
                let more = NSMenuItem(title: "查看完整榜单（共 \(items.count) 条）",
                                      action: #selector(openHotPage), keyEquivalent: "")
                more.target = self
                menu.addItem(more)
            }
        }

        menu.addItem(.separator())

        // 切换控制
        menu.addItem(actionItem("◀ 上一条", #selector(prevItem)))
        menu.addItem(actionItem("下一条 ▶", #selector(nextItem)))
        let pauseItem = actionItem(paused ? "继续轮播" : "暂停轮播", #selector(togglePause))
        pauseItem.state = paused ? .on : .off
        menu.addItem(pauseItem)

        menu.addItem(speedMenu())
        menu.addItem(charsMenu())

        let flame = actionItem("显示火焰图标", #selector(toggleIcon))
        flame.state = prefs.showIcon ? .on : .off
        menu.addItem(flame)

        menu.addItem(.separator())

        menu.addItem(actionItem("立即刷新", #selector(refreshNow)))
        menu.addItem(refreshMenu())

        let login = actionItem("登录时自动启动", #selector(toggleLogin))
        login.state = LoginItem.isEnabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        menu.addItem(actionItem("退出", #selector(quit)))
    }

    private func headerText() -> String {
        var parts: [String] = []
        if let d = lastUpdate {
            let f = DateFormatter()
            f.dateFormat = "HH:mm"
            parts.append("更新于 " + f.string(from: d))
        } else {
            parts.append("尚未获取数据")
        }
        if let e = lastError {
            parts.append("⚠︎ " + e)
        }
        return "微博热搜 · " + parts.joined(separator: " · ")
    }

    private func listMenuItem(_ item: HotItem, displayIndex: Int) -> NSMenuItem {
        let mi = NSMenuItem(title: "\(displayIndex). \(item.word)",
                            action: #selector(openItem(_:)), keyEquivalent: "")
        mi.target = self
        mi.representedObject = displayIndex
        mi.state = (displayIndex - 1 == index) ? .on : .off

        let s = NSMutableAttributedString()

        s.append(NSAttributedString(string: String(format: "%2d", displayIndex) + "   ", attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: NSColor.secondaryLabelColor
        ]))

        var wordAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13)
        ]
        if displayIndex <= 3 {
            wordAttrs[.foregroundColor] = NSColor.systemRed
        }
        s.append(NSAttributedString(string: item.word, attributes: wordAttrs))

        if !item.tag.isEmpty {
            s.append(NSAttributedString(string: "  " + item.tag, attributes: [
                .font: NSFont.systemFont(ofSize: 10, weight: .bold),
                .foregroundColor: NSColor.systemOrange
            ]))
        }

        s.append(NSAttributedString(string: "   " + hotText(item.hot), attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular),
            .foregroundColor: NSColor.tertiaryLabelColor
        ]))

        mi.attributedTitle = s
        return mi
    }

    private func actionItem(_ title: String, _ sel: Selector) -> NSMenuItem {
        let mi = NSMenuItem(title: title, action: sel, keyEquivalent: "")
        mi.target = self
        return mi
    }

    private func speedMenu() -> NSMenuItem {
        let mi = NSMenuItem(title: "轮播速度", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        sub.autoenablesItems = false
        for s in [3.0, 5.0, 10.0, 20.0, 30.0] {
            let c = NSMenuItem(title: "\(Int(s)) 秒", action: #selector(setSpeed(_:)), keyEquivalent: "")
            c.target = self
            c.representedObject = s
            c.state = (abs(prefs.rotateInterval - s) < 0.01) ? .on : .off
            sub.addItem(c)
        }
        mi.submenu = sub
        return mi
    }

    private func charsMenu() -> NSMenuItem {
        let mi = NSMenuItem(title: "菜单栏显示字数", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        sub.autoenablesItems = false
        for n in [8, 12, 16, 20, -1] {
            let c = NSMenuItem(title: n > 0 ? "\(n) 字" : "不限制",
                               action: #selector(setChars(_:)), keyEquivalent: "")
            c.target = self
            c.representedObject = n
            c.state = (prefs.maxChars == n) ? .on : .off
            sub.addItem(c)
        }
        mi.submenu = sub
        return mi
    }

    private func refreshMenu() -> NSMenuItem {
        let mi = NSMenuItem(title: "刷新频率", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        sub.autoenablesItems = false
        for s in [60.0, 300.0, 600.0, 1800.0] {
            let title = s < 60 ? "\(Int(s)) 秒" : "\(Int(s / 60)) 分钟"
            let c = NSMenuItem(title: title, action: #selector(setRefresh(_:)), keyEquivalent: "")
            c.target = self
            c.representedObject = s
            c.state = (abs(prefs.refreshInterval - s) < 0.01) ? .on : .off
            sub.addItem(c)
        }
        mi.submenu = sub
        return mi
    }

    // MARK: - 动作

    @objc private func openItem(_ sender: NSMenuItem) {
        guard let i = sender.representedObject as? Int, items.indices.contains(i - 1) else { return }
        openSearch(items[i - 1].word)
    }

    @objc private func openHotPage() {
        if let url = URL(string: "https://s.weibo.com/top/summary") {
            NSWorkspace.shared.open(url)
        }
    }

    private func openSearch(_ word: String) {
        var comps = URLComponents(string: "https://s.weibo.com/weibo")
        comps?.queryItems = [URLQueryItem(name: "q", value: word)]
        if let url = comps?.url {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func prevItem() {
        guard !items.isEmpty else { return }
        index = (index - 1 + items.count) % items.count
        renderTitle()
    }

    @objc private func nextItem() {
        guard !items.isEmpty else { return }
        index = (index + 1) % items.count
        renderTitle()
    }

    @objc private func togglePause() {
        paused.toggle()
        scheduleRotate()
    }

    @objc private func setSpeed(_ sender: NSMenuItem) {
        guard let v = sender.representedObject as? Double else { return }
        prefs.rotateInterval = v
        scheduleRotate()
    }

    @objc private func setChars(_ sender: NSMenuItem) {
        guard let v = sender.representedObject as? Int else { return }
        prefs.maxChars = v
        renderTitle(animated: false)
    }

    @objc private func setRefresh(_ sender: NSMenuItem) {
        guard let v = sender.representedObject as? Double else { return }
        prefs.refreshInterval = v
        scheduleRefresh()
    }

    @objc private func toggleIcon() {
        prefs.showIcon.toggle()
        itemView.showsIcon = prefs.showIcon
        renderTitle(animated: false)
    }

    @objc private func refreshNow() {
        refresh()
    }

    @objc private func toggleLogin() {
        LoginItem.setEnabled(!LoginItem.isEnabled)
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    // MARK: - 工具

    private func hotText(_ n: Int) -> String {
        if n >= 100_000_000 { return String(format: "%.1f亿", Double(n) / 100_000_000) }
        if n >= 10_000 { return String(format: "%.0f万", Double(n) / 10_000) }
        return "\(n)"
    }
}
