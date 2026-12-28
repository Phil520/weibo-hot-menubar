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

    /// 应用图标：圆角底板 + 青蓝紫渐变 + 白色火焰（热点符号）
    static func appIcon(pixels: CGFloat = 1024) -> NSImage {
        NSImage(size: NSSize(width: pixels, height: pixels), flipped: true) { rect in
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
            drawHotMark(ctx, size: S)
            ctx.restoreGState()
            return true
        }
    }

    /// 火焰外轮廓（热点符号），100x100 设计网格（y 向下）
    static func hotFlamePath() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 60, y: 3))                                       // 主尖
        p.addCurve(to: CGPoint(x: 75, y: 40),                                  // 右侧收腰
                   control1: CGPoint(x: 71, y: 15),
                   control2: CGPoint(x: 75, y: 30))
        p.addCurve(to: CGPoint(x: 88, y: 63),                                  // 右侧鼓出
                   control1: CGPoint(x: 75, y: 48),
                   control2: CGPoint(x: 87, y: 54))
        p.addCurve(to: CGPoint(x: 53, y: 99),                                  // 底部
                   control1: CGPoint(x: 88, y: 84),
                   control2: CGPoint(x: 73, y: 99))
        p.addCurve(to: CGPoint(x: 16, y: 66),                                  // 左下上行
                   control1: CGPoint(x: 36, y: 99),
                   control2: CGPoint(x: 16, y: 85))
        p.addCurve(to: CGPoint(x: 26, y: 26),                                  // 左侧分叉尖
                   control1: CGPoint(x: 16, y: 52),
                   control2: CGPoint(x: 19, y: 38))
        p.addCurve(to: CGPoint(x: 40, y: 46),                                  // 分叉凹口
                   control1: CGPoint(x: 31, y: 34),
                   control2: CGPoint(x: 37, y: 40))
        p.addCurve(to: CGPoint(x: 60, y: 3),                                   // 陡直回主尖
                   control1: CGPoint(x: 44, y: 26),
                   control2: CGPoint(x: 53, y: 11))
        p.closeSubpath()
        return p
    }

    /// 火心（内部小火舌，负空间镂空），100x100 网格
    static func hotCorePath() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 55, y: 54))                                      // 小火舌尖
        p.addCurve(to: CGPoint(x: 62, y: 77),                                  // 右侧弯下
                   control1: CGPoint(x: 58, y: 62),
                   control2: CGPoint(x: 63, y: 69))
        p.addCurve(to: CGPoint(x: 51, y: 89),                                  // 底部
                   control1: CGPoint(x: 62, y: 85),
                   control2: CGPoint(x: 58, y: 89))
        p.addCurve(to: CGPoint(x: 43, y: 78),                                  // 左下回收
                   control1: CGPoint(x: 45, y: 89),
                   control2: CGPoint(x: 42, y: 84))
        p.addCurve(to: CGPoint(x: 55, y: 54),                                  // 左侧长弧回尖
                   control1: CGPoint(x: 44, y: 70),
                   control2: CGPoint(x: 50, y: 62))
        p.closeSubpath()
        return p
    }

    /// 四角小星芒（热点火花），中心 cx/cy，半径 r
    static func sparklePath(cx: CGFloat, cy: CGFloat, r: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let t = r * 0.16
        p.move(to: CGPoint(x: cx, y: cy - r))
        p.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx + t, y: cy - t))
        p.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx + t, y: cy + t))
        p.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx - t, y: cy + t))
        p.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx - t, y: cy - t))
        p.closeSubpath()
        return p
    }

    /// 在 S x S 画布（原点左上）上绘制：渐变底 + 白色火焰
    static func drawHotMark(_ ctx: CGContext, size S: CGFloat) {
        let k = S / 1024

        // 背景渐变：左上青 #06c8eb → 中间蓝 #3674ed → 右下紫 #9252de
        let bgColors = [
            CGColor(red: 0x06 / 255.0, green: 0xc8 / 255.0, blue: 0xeb / 255.0, alpha: 1),
            CGColor(red: 0x36 / 255.0, green: 0x74 / 255.0, blue: 0xed / 255.0, alpha: 1),
            CGColor(red: 0x92 / 255.0, green: 0x52 / 255.0, blue: 0xde / 255.0, alpha: 1)
        ]
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: bgColors as CFArray,
                                 locations: [0, 0.5, 1]) {
            ctx.drawLinearGradient(grad,
                                   start: CGPoint(x: 0, y: 0),
                                   end: CGPoint(x: S, y: S),
                                   options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }

        // 火焰：高约 600，居中略偏下
        let flameHeight: CGFloat = 610 * k
        let sc = flameHeight / 100
        let originX = (S - 100 * sc) / 2 - 6 * k
        let originY = (S - 100 * sc) / 2 - 14 * k

        // 外焰 + 火心（even-odd 让火心透出背景）
        ctx.saveGState()
        ctx.translateBy(x: originX, y: originY)
        ctx.scaleBy(x: sc, y: sc)
        ctx.addPath(hotFlamePath())
        ctx.addPath(hotCorePath())
        ctx.clip(using: .evenOdd)

        let fgColors = [
            CGColor(red: 1, green: 1, blue: 1, alpha: 1),
            CGColor(red: 0xd6 / 255.0, green: 0xf3 / 255.0, blue: 0xff / 255.0, alpha: 1)
        ]
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: fgColors as CFArray,
                                 locations: [0, 1]) {
            ctx.drawLinearGradient(grad,
                                   start: CGPoint(x: 40, y: 0),
                                   end: CGPoint(x: 70, y: 100),
                                   options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()

        // 右上两颗火星（四角小星芒）
        ctx.saveGState()
        ctx.translateBy(x: originX, y: originY)
        ctx.scaleBy(x: sc, y: sc)
        ctx.setFillColor(CGColor(red: 0xee / 255.0, green: 0xfc / 255.0, blue: 1, alpha: 1))
        ctx.addPath(sparklePath(cx: 84, cy: 15, r: 6.5))
        ctx.addPath(sparklePath(cx: 92, cy: 32, r: 3.6))
        ctx.fillPath()
        ctx.restoreGState()
    }
}
