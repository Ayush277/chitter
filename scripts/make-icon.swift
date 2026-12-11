// Builds Resources/AppIcon.icns from the website's mascot icon. Usage: swift scripts/make-icon.swift (from the repo root)
import AppKit
let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
guard let art = NSImage(contentsOf: root.appendingPathComponent("site/icon.svg")) else { fatalError("site/icon.svg not readable") }
let set = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: set)
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for (points, scale) in [16, 32, 128, 256, 512].flatMap({ p in [(p, 1), (p, 2)] }) {
    let px = points * scale
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let margin = CGFloat(px) * 0.09          // Dock icons keep a clear border around the tile
    art.draw(in: NSRect(x: margin, y: margin, width: CGFloat(px) - 2 * margin, height: CGFloat(px) - 2 * margin))
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
    try rep.representation(using: .png, properties: [:])!.write(to: set.appendingPathComponent(name))
}
let tool = Process()
tool.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
tool.arguments = ["-c", "icns", set.path, "-o", root.appendingPathComponent("Resources/AppIcon.icns").path]
try tool.run(); tool.waitUntilExit()
print(tool.terminationStatus == 0 ? "wrote Resources/AppIcon.icns" : "iconutil failed")
