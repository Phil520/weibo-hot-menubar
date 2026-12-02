import AppKit

enum IconFactory {

    /// 火焰轮廓，24x24 设计网格（y 向下）
    static func flamePath() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 12.6, y: 1.2))                                   // 主尖
        p.addCurve(to: CGPoint(x: 17.9, y: 15.4),                              // 右侧收窄下行
                   control1: CGPoint(x: 15.2, y: 6.4),
                   control2: CGPoint(x: 17.9, y: 10.8))
        p.addCurve(to: CGPoint(x: 12.3, y: 22.7),                              // 底部右
                   control1: CGPoint(x: 17.9, y: 19.9),
                   control2: CGPoint(x: 15.4, y: 22.7))
        p.addCurve(to: CGPoint(x: 6.4, y: 16.6),                               // 底部左
                   control1: CGPoint(x: 9.2, y: 22.7),
                   control2: CGPoint(x: 6.4, y: 20.2))
        p.addCurve(to: CGPoint(x: 7.6, y: 10.2),                               // 左侧上行至侧尖
                   control1: CGPoint(x: 6.4, y: 13.8),
                   control2: CGPoint(x: 6.9, y: 11.6))
        p.addCurve(to: CGPoint(x: 9.6, y: 12.6),                               // 分叉凹口
                   control1: CGPoint(x: 8.2, y: 11.2),
                   control2: CGPoint(x: 8.9, y: 12.0))
        p.addCurve(to: CGPoint(x: 12.6, y: 1.2),                               // 陡直回主尖
                   control1: CGPoint(x: 9.8, y: 8.6),
                   control2: CGPoint(x: 11.2, y: 3.8))
        p.closeSubpath()
        return p
    }

    // 火焰在 24 网格中的实际包围盒
    static let flameBox = CGRect(x: 6.4, y: 1.2, width: 11.5, height: 21.5)

    /// 菜单栏用的 template 图标（单色，系统自动适配深浅色菜单栏）
    static func menuBarFlame(height: CGFloat = 18) -> NSImage {
        let box = flameBox
        let w = max(6, height * box.width / box.height)
        let img = NSImage(size: NSSize(width: w, height: height), flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let s = rect.height / box.height
            ctx.saveGState()
            ctx.scaleBy(x: s, y: s)
            ctx.translateBy(x: -box.minX + (rect.width / s - box.width) / 2, y: -box.minY)
            ctx.addPath(flamePath())
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.fillPath()
            ctx.restoreGState()
            return true
        }
        img.isTemplate = true
        return img
    }

    /// Finder / 启动台里用的应用图标
    static func appIcon(pixels: CGFloat = 1024) -> NSImage {
        let box = flameBox
        return NSImage(size: NSSize(width: pixels, height: pixels), flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let S = rect.width

            // 圆角底板（Big Sur 图标比例：留边约 10%，圆角半径 ≈ 边长的 22.4%）
            let inset = S * 0.098
            let plate = CGRect(x: inset, y: inset, width: S - inset * 2, height: S - inset * 2)
            let radius = plate.width * 0.224
            let platePath = CGPath(roundedRect: plate, cornerWidth: radius, cornerHeight: radius, transform: nil)

            ctx.saveGState()
            ctx.addPath(platePath)
            ctx.clip()
            let colors = [
                NSColor(srgbRed: 1.00, green: 0.49, blue: 0.24, alpha: 1).cgColor,
                NSColor(srgbRed: 0.90, green: 0.16, blue: 0.32, alpha: 1).cgColor
            ]
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors as CFArray, locations: [0, 1]) {
                ctx.drawLinearGradient(grad,
                                       start: CGPoint(x: plate.minX, y: plate.minY),
                                       end: CGPoint(x: plate.maxX, y: plate.maxY),
                                       options: [])
            }
            ctx.restoreGState()

            // 白色火苗
            let flameH = S * 0.50
            let flameW = flameH * box.width / box.height
            let s = flameH / box.height
            ctx.saveGState()
            ctx.translateBy(x: (S - flameW) / 2, y: (S - flameH) / 2 - S * 0.02)
            ctx.scaleBy(x: s, y: s)
            ctx.translateBy(x: -box.minX, y: -box.minY)
            ctx.addPath(flamePath())
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.fillPath()
            ctx.restoreGState()

            return true
        }
    }
}
