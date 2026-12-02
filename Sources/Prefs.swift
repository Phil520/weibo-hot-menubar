import Foundation

/// 偏好设置与本地缓存，全部走 UserDefaults
final class Prefs {
    static let shared = Prefs()
    private let d = UserDefaults.standard

    private enum Key {
        static let rotate     = "rotateInterval"
        static let refresh    = "refreshInterval"
        static let maxChars   = "maxChars"
        static let icon       = "showIcon"
        static let menuCount  = "menuCount"
        static let cache      = "cacheItems"
        static let cacheDate  = "cacheDate"
    }

    /// 轮播间隔（秒）
    var rotateInterval: Double {
        get { let v = d.double(forKey: Key.rotate); return v >= 1 ? v : 5 }
        set { d.set(newValue, forKey: Key.rotate) }
    }

    /// 自动刷新间隔（秒）
    var refreshInterval: Double {
        get { let v = d.double(forKey: Key.refresh); return v >= 30 ? v : 300 }
        set { d.set(newValue, forKey: Key.refresh) }
    }

    /// 菜单栏一条最多显示多少字，-1 表示不限制
    var maxChars: Int {
        get { d.object(forKey: Key.maxChars) == nil ? 10 : d.integer(forKey: Key.maxChars) }
        set { d.set(newValue, forKey: Key.maxChars) }
    }

    /// 菜单栏是否显示火焰图标
    var showIcon: Bool {
        get { d.object(forKey: Key.icon) == nil ? true : d.bool(forKey: Key.icon) }
        set { d.set(newValue, forKey: Key.icon) }
    }

    /// 下拉菜单里列出多少条
    var menuCount: Int {
        get { let v = d.integer(forKey: Key.menuCount); return v > 0 ? v : 20 }
        set { d.set(newValue, forKey: Key.menuCount) }
    }

    var cachedItems: [HotItem] {
        get {
            guard let data = d.data(forKey: Key.cache),
                  let list = try? JSONDecoder().decode([HotItem].self, from: data) else { return [] }
            return list
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                d.set(data, forKey: Key.cache)
            }
        }
    }

    var cachedDate: Date? {
        get { d.object(forKey: Key.cacheDate) as? Date }
        set { d.set(newValue, forKey: Key.cacheDate) }
    }
}
