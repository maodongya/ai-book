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

let leftPath = CommandLine.arguments[1]
let rightPath = CommandLine.arguments[2]
let outPath = CommandLine.arguments[3]
let outW = CGFloat(Double(CommandLine.arguments[4])!)
let outH = CGFloat(Double(CommandLine.arguments[5])!)

guard let left = loadImage(leftPath), let right = loadImage(rightPath) else {
    fputs("Failed to load images\n", stderr)
    exit(1)
}

let margin: CGFloat = 40
let gap: CGFloat = 32
let contentH = outH - margin * 2
let maxEachW = (outW - margin * 2 - gap) / 2

func fitSize(_ img: NSImage, height: CGFloat, maxW: CGFloat) -> NSSize {
    var w = height * (img.size.width / img.size.height)
    var h = height
    if w > maxW {
        w = maxW
        h = w * (img.size.height / img.size.width)
    }
    return NSSize(width: w, height: h)
}

let s1 = fitSize(left, height: contentH, maxW: maxEachW)
let s2 = fitSize(right, height: contentH, maxW: maxEachW)
let rowH = max(s1.height, s2.height)
let rowW = s1.width + s2.width + gap

let canvas = NSImage(size: NSSize(width: outW, height: outH))
canvas.lockFocus()
NSColor(red: 0.12, green: 0.14, blue: 0.11, alpha: 1).setFill()
NSBezierPath(rect: NSRect(x: 0, y: 0, width: outW, height: outH)).fill()

var x = (outW - rowW) / 2
let y1 = (outH - s1.height) / 2
let y2 = (outH - s2.height) / 2

resized(left, to: s1).draw(in: NSRect(x: x, y: y1, width: s1.width, height: s1.height))
x += s1.width + gap
resized(right, to: s2).draw(in: NSRect(x: x, y: y2, width: s2.width, height: s2.height))
canvas.unlockFocus()

guard let tiff = canvas.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
try! png.write(to: URL(fileURLWithPath: outPath))
print("Wrote \(outPath) \(Int(outW))x\(Int(outH))")