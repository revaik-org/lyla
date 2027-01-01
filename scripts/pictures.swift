// Draws the app's pictures for Windows and Linux, which have no SVG renderer Lyla can use:
// assets/pictures/<name>.rgba, 256 by 256, 8 bits a channel, without the alpha multiplied in,
// as `lyla_picture` gives them on the Mac. Run it on a Mac after changing an SVG:
//     swift scripts/pictures.swift
import AppKit

let side = 256
let names = [("icon", "assets/icon.svg")] + ["idle", "calm", "focused", "tired", "low"].map { ($0, "assets/mascot/\($0).svg") }
try FileManager.default.createDirectory(atPath: "assets/pictures", withIntermediateDirectories: true)
for (name, path) in names {
    guard let picture = NSImage(contentsOfFile: path) else { fatalError("cannot read \(path)") }
    var rgba = [UInt8](repeating: 0, count: side * side * 4)
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    rgba.withUnsafeMutableBytes { raw in
        let into = CGContext(data: raw.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                             space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: into, flipped: false)
        picture.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
        NSGraphicsContext.restoreGraphicsState()
    }
    for at in stride(from: 0, to: rgba.count, by: 4) {
        let alpha = UInt32(rgba[at + 3])
        if alpha == 0 || alpha == 255 { continue }
        for part in 0..<3 { rgba[at + part] = UInt8(min(255, UInt32(rgba[at + part]) * 255 / alpha)) }
    }
    try Data(rgba).write(to: URL(fileURLWithPath: "assets/pictures/\(name).rgba"))
    print("assets/pictures/\(name).rgba")
}
