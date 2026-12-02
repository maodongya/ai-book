import AppKit
import Foundation

func loadImage(_ path: String) -> NSImage? { NSImage(contentsOfFile: path) }

func resized(_ img: NSImage, to target: NSSize) -> NSImage {
    let out = NSImage(size: target)
    out.lockFocus()
    NSGraphicsContext.current?.imageInterpolation = .high
    img.draw(in: NSRect(origin: .zero, size: target), from: .zero, operation: .copy, fraction: 1)
    out.unlockFocus()
    return out
}

func fitSize(_ img: NSImage, height: CGFloat, maxW: CGFloat) -> NSSize {
    var w = height * (img.size.width / img.size.height)
    var h = height
    if w > maxW {
        w = maxW
        h = w * (img.size.height / img.size.width)
    }
    return NSSize(width: w, height: h)
}

let argc = CommandLine.arguments.count
let outH = CGFloat(Double(CommandLine.arguments[argc - 1])!)
let outW = CGFloat(Double(CommandLine.arguments[argc - 2])!)
let outPath = CommandLine.arguments[argc - 3]
let paths = Array(CommandLine.arguments[1..<(argc - 3)])

let images = paths.compactMap(loadImage)
guard images.count == paths.count, images.count >= 2 else {
    fputs("Failed to load images\n", stderr)
    exit(1)
}

let margin: CGFloat = 48
let gap: CGFloat = 36
let contentH = outH - margin * 2
let n = CGFloat(images.count)
let maxEachW = (outW - margin * 2 - gap * (n - 1)) / n

let sizes = images.map { fitSize($0, height: contentH, maxW: maxEachW) }
let rowW = sizes.reduce(0) { $0 + $1.width } + gap * (n - 1)

let canvas = NSImage(size: NSSize(width: outW, height: outH))
canvas.lockFocus()
NSColor(red: 0.12, green: 0.14, blue: 0.11, alpha: 1).setFill()
NSBezierPath(rect: NSRect(x: 0, y: 0, width: outW, height: outH)).fill()

var x = (outW - rowW) / 2
for (img, sz) in zip(images, sizes) {
    let y = (outH - sz.height) / 2
    resized(img, to: sz).draw(in: NSRect(x: x, y: y, width: sz.width, height: sz.height))
    x += sz.width + gap
}
canvas.unlockFocus()

guard let tiff = canvas.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
try! png.write(to: URL(fileURLWithPath: outPath))
print("Wrote \(outPath) \(Int(outW))x\(Int(outH))")