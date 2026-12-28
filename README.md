<p align="center">
  <img src="https://raw.githubusercontent.com/Phil520/weibo-hot-menubar/main/docs/logo.png" width="140" alt="微博热搜 logo">
</p>

# 微博热搜 · 菜单栏工具

[![version](https://img.shields.io/badge/version-1.1.0-4f7cff)](https://github.com/Phil520/weibo-hot-menubar/releases)
![platform](https://img.shields.io/badge/macOS-13%2B%20%7C%20universal-111111)
![license](https://img.shields.io/badge/license-MIT-2ea44f)

macOS 菜单栏小工具：抓取微博实时热搜榜，在屏幕右上角一条一条轮播，带编号。

![菜单栏效果](https://raw.githubusercontent.com/Phil520/weibo-hot-menubar/main/docs/menubar.png)

左侧是自绘的火焰图标（单色 template，随深浅色菜单栏自动反色），右边是编号 + 热搜词。
换条时文字向上翻走、下一条从下方接上，图标固定不动。

## 关于原创

- 本项目由 **huihui（GitHub [@Phil520](https://github.com/Phil520)）** 原创设计与开发，首次发布于 2026 年 12 月；本仓库是唯一官方来源。
- **代码**：抓取、解析、菜单栏轮播、翻页动画、开机自启全部由作者手写，纯 AppKit、无第三方库（实现细节见下文「实现上的两个坑」）。
- **Logo 与图标**：青蓝紫渐变底、白色火焰加星芒火星的应用图标，以及菜单栏里的单色火焰，均为作者原创设计，用贝塞尔路径在 [`Sources/IconFactory.swift`](Sources/IconFactory.swift) 里逐笔绘制，不是网图，也不是现成模板。
- 按 MIT 协议开源，欢迎学习、自用和二次修改；转载或引用请注明出处并保留作者署名，请勿删去署名后当成自己的原创作品发布。

## 安装

需要 macOS 13+（Apple Silicon 与 Intel 均可），只依赖 Xcode 命令行工具（`xcode-select --install`），无第三方库。

也可以不编译，直接下 [Releases](https://github.com/Phil520/weibo-hot-menubar/releases) 里的压缩包，解压后把 `微博热搜.app` 拖到「应用程序」即可。

```bash
git clone https://github.com/Phil520/weibo-hot-menubar.git
cd weibo-hot-menubar
./build.sh      # 编译，产物在 dist/微博热搜.app
./install.sh    # 装到 /Applications 并启动
```

装好后菜单栏右上角会出现火焰图标，开始轮播。想开机自启：点图标 → 勾选「登录时自动启动」。

## 用法

**看**：菜单栏上一直滚动显示当前热搜，默认 5 秒换下一条，50 条循环。

**点**：点一下图标弹出完整榜单。

| 菜单项 | 作用 |
| --- | --- |
| 顶部一行 | 上次更新时间；抓取失败会显示原因 |
| 热搜列表 | 前 20 条，带编号 / 标签（新·热·沸）/ 热度，前三条红色，当前正在显示的那条打勾 |
| 点任意一条 | 浏览器打开微博搜索该词 |
| 查看完整榜单 | 打开微博热搜主页 |
| 上一条 / 下一条 | 手动切换，不打断轮播 |
| 暂停轮播 | 停住不动，方便细看 |
| 轮播速度 | 3 / 5 / 10 / 20 / 30 秒 |
| 菜单栏显示字数 | 8 / 12 / 16 / 20 字或「不限制」，字越少占的菜单栏越窄 |
| 显示火焰图标 | 只留文字，省出一点菜单栏宽度 |
| 立即刷新 | 手动拉取一次 |
| 刷新频率 | 1 / 5 / 10 / 30 分钟，默认 5 分钟 |
| 登录时自动启动 | 开机自动跑 |
| 退出 | 关掉工具 |

## 几个已知边界

- **数据来自微博官方接口** `weibo.com/ajax/side/hotSearch`，非官方开放 API。微博改了接口结构，抓取就会失败，菜单顶部会显示错误原因，此时程序仍会用上一次的缓存继续轮播，不会白屏。
- **广告位会被过滤掉**，所以编号是过滤后的连续序号，可能跟微博页面上带广告的排名差一两位。
- **不登录、不抓 cookie、不上传任何数据**，纯本地请求 + 本地缓存。
- **菜单栏空间有限**：这个工具宽度跟着文字长度走，如果你打开了很多个菜单栏图标，它可能被系统挤到偏左甚至隐藏，把「菜单栏显示字数」调小即可。
- 单实例运行，重复双击只会有一个图标。

## 实现上的两个坑（改代码前先看）

**一、微博接口要凑齐请求头。** 只带 User-Agent 会返回 `{"error":"Forbidden"}`，必须同时带 `Referer`、`Origin`、`X-Requested-With: XMLHttpRequest`、`Accept`。另外 `s.weibo.com/top/summary`（302）和 `ajax/statuses/hot_band`（403）都不可用。

**二、NSStatusBarWindow 里的图层不可靠。** 第一版用 CATextLayer + CABasicAnimation 做翻页，实测两个问题：CA 隐式/显式动画会被吞掉（文字瞬间切换），`masksToBounds` 和 `CALayer.mask` 也不保证生效（文字滑出时会画到菜单栏外面）。

所以现在的做法是：

- 文字不用 layer，改在 `StatusItemView.draw(_:)` 里用 `NSAttributedString` 直接绘制；
- 翻页动画用 60Hz 定时器手动插值，不用 Core Animation；
- 位移压到文字行高的 18% 以内，配合透明度交叉淡入淡出——即使窗口不按 bounds 裁剪，文字也不会溢出到菜单栏外；
- 每帧绘制前 `ctx.clear` 掉文字区，否则透明背景会留下上一帧的残影；
- 文字颜色显式取白/黑（按 `effectiveAppearance` 判断），不能用 `NSColor.labelColor`：CATextLayer / 自绘路径不走菜单栏的 vibrancy 环境，深色菜单栏下 `labelColor` 会解析成接近黑色，等于看不见。

## 卸载

```bash
# 退出并删除
pkill -f "微博热搜.app/Contents/MacOS/WeiboHot"
rm -rf "/Applications/微博热搜.app"
# 清掉开机自启（如果开过）
rm -f ~/Library/LaunchAgents/com.bean.weibohot.plist
# 清掉偏好与缓存（可选）
defaults delete com.bean.weibohot
```

## 改代码

```
weibo-hot-menubar/
├── Sources/
│   ├── main.swift             入口、单实例锁
│   ├── AppDelegate.swift      状态栏、菜单、轮播逻辑
│   ├── StatusItemView.swift   图标 + 可翻页的文字（自绘 + 定时器插值）
│   ├── IconFactory.swift      火焰图标的贝塞尔路径（菜单栏单色 / 应用彩色）
│   ├── HotSearchService.swift 抓取与解析
│   ├── Prefs.swift            偏好设置与缓存
│   └── LoginItem.swift        开机自启（LaunchAgent）
├── AppIcon.icns            应用图标（由 IconFactory.swift 生成）
├── docs/                   README 用的 logo 与效果图
├── Info.plist
├── build.sh                   编译打包 → dist/微博热搜.app
└── install.sh                 安装到 /Applications 并启动
```

改完重新发布：

```bash
cd weibo-hot-menubar
./build.sh && ./install.sh
```

纯 AppKit，无第三方依赖，`swiftc` 直接编译。要求 macOS 13 及以上。

## 版本记录

| 版本 | 日期 | 内容 |
| --- | --- | --- |
| **v1.1.0** | 2026-12-28 | 全新原创 Logo：青蓝紫渐变底 + 白色火焰热点符号 + 星芒火星，应用图标同步更新 |
| **v1.0.0** | 2026-12-02 | 首个公开版本：菜单栏热搜轮播、上翻过渡动画、通用二进制 |

## 许可证

MIT，见 [LICENSE](LICENSE)。版权归原作者 huihui（Phil520）所有。
