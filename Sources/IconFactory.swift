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

    /// 应用图标：圆角底板 + 青蓝紫渐变 + 白色微博眼（眼睛 + 信号弧）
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
            drawWeiboMark(ctx, size: S)
            ctx.restoreGState()
            return true
        }
    }

    /// 在 S x S 画布（原点左上）上绘制：渐变底 + 微博眼
    static func drawWeiboMark(_ ctx: CGContext, size S: CGFloat) {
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

        // 眼睛（椭圆 + 瞳孔镂空，瞳孔处透出背景）
        let eyeCenter = CGPoint(x: 420 * k, y: 612 * k)
        let eyeRX = 232 * k, eyeRY = 150 * k
        let eyeRect = CGRect(x: eyeCenter.x - eyeRX, y: eyeCenter.y - eyeRY,
                             width: eyeRX * 2, height: eyeRY * 2)
        let pupilR = 60 * k
        let pupilRect = CGRect(x: eyeCenter.x - pupilR, y: eyeCenter.y - pupilR,
                               width: pupilR * 2, height: pupilR * 2)

        ctx.saveGState()
        ctx.addEllipse(in: eyeRect)
        ctx.addEllipse(in: pupilRect)
        ctx.clip(using: .evenOdd)
        let eyeColors = [
            CGColor(red: 1, green: 1, blue: 1, alpha: 1),
            CGColor(red: 0xc9 / 255.0, green: 0xf0 / 255.0, blue: 0xfe / 255.0, alpha: 1)
        ]
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: eyeColors as CFArray,
                                 locations: [0, 1]) {
            ctx.drawLinearGradient(grad,
                                   start: CGPoint(x: 0, y: 0),
                                   end: CGPoint(x: S, y: S),
                                   options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()

        // 右上两道信号弧
        ctx.setStrokeColor(CGColor(red: 0xee / 255.0, green: 0xfc / 255.0, blue: 1, alpha: 1))
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        for (radius, width) in [(272.0, 44.0), (380.0, 44.0)] {
            ctx.setLineWidth(CGFloat(width) * k)
            ctx.addArc(center: eyeCenter,
                       radius: CGFloat(radius) * k,
                       startAngle: -74 * .pi / 180,
                       endAngle: -12 * .pi / 180,
                       clockwise: false)
            ctx.strokePath()
        }
    }
}
