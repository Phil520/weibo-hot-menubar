import AppKit
import Darwin

// 单实例保护：重复双击时只保留第一个进程
let lockDir = NSHomeDirectory() + "/Library/Application Support/WeiboHot"
try? FileManager.default.createDirectory(atPath: lockDir, withIntermediateDirectories: true)
let lockFD = open(lockDir + "/instance.lock", O_CREAT | O_RDWR, 0o644)
if lockFD >= 0 && flock(lockFD, LOCK_EX | LOCK_NB) != 0 {
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
