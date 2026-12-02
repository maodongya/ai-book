import AppKit
import Foundation

func loadImage(_ path: String) -> NSImage? {
    NSImage(contentsOfFile: path)
}

func splitComposite(_ img: NSImage) -> (phone: NSImage, ipad: NSImage) {
    guard let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        fatalError("Cannot get CGImage")
    }
    let w = cg.width
    let h = cg.height

  // Find vertical split by scanning center columns for max horizontal gradient (device gap)
    let data = cg.dataProvider!.data! as Data
    let bpp = 4
    let rowBytes = cg.bytesPerRow

    var bestX = w / 2
    var bestScore: Double = 0
    for x in (w / 4)..<(3 * w / 4) {
        var score: Double = 0
        for y in h / 8..<(7 * h / 8) {
            let i = y * rowBytes + x * bpp
            if i + 8 >= data.count { continue }
            let l = Double(data[i]) + Double(data[i + 1]) + Double(data[i + 2])
            let r = Double(data[i + bpp]) + Double(data[i + bpp + 1]) + Double(data[i + bpp + 2])
            score += abs(l - r)
        }
        if score > bestScore {
            bestScore = score
            bestX = x
        }
    }

    // Refine: use valley in dark pixels (background strip between devices)
    var minDark = w
    var darkX = bestX
    for x in (w / 3)..<(2 * w / 3) {
        var darkCount = 0
        for y in 0..<h {
            let i = y * rowBytes + x * bpp
            if i + 2 >= data.count { continue }
            let brightness = (Int(data[i]) + Int(data[i + 1]) + Int(data[i + 2])) / 3
            if brightness < 60 { darkCount += 1 }
        }
        if darkCount > h / 3 && abs(x - w / 2) < abs(darkX - w / 2) + 200 {
            if darkCount > minDark || abs(x - w / 2) < abs(darkX - w / 2) {
                darkX = x
                minDark = darkCount
            }
        }
    }
    let splitX = darkX

    func crop(_ rect: CGRect) -> NSImage {
        let cropped = cg.cropping(to: CGRect(
            x: rect.origin.x * CGFloat(w) / img.size.width,
            y: rect.origin.y * CGFloat(h) / img.size.height,
            width: rect.width * CGFloat(w) / img.size.width,
            height: rect.height * CGFloat(h) / img.size.height
        ))!
        let out = NSImage(cgImage: cropped, size: NSSize(width: cropped.width, height: cropped.height))
        return out
    }

    // Use pixel rects
    let leftRect = CGRect(x: 0, y: 0, width: splitX - 8, height: h)
    let rightRect = CGRect(x: splitX + 8, y: 0, width: w - splitX - 8, height: h)

    let leftCG = cg.cropping(to: leftRect)!
    let rightCG = cg.cropping(to: rightRect)!
    return (
        NSImage(cgImage: leftCG, size: NSSize(width: leftCG.width, height: leftCG.height)),
        NSImage(cgImage: rightCG, size: NSSize(width: rightCG.width, height: rightCG.height))
    )
}

func resized(_ img: NSImage, to target: NSSize) -> NSImage {
    let out = NSImage(size: target)
    out.lockFocus()
    NSGraphicsContext.current?.imageInterpolation = .high
    img.draw(in: NSRect(origin: .zero, size: target), from: .zero, operation: .copy, fraction: 1)
    out.unlockFocus()
    return out
}

func scaleToFitHeight(_ img: NSImage, height: CGFloat) -> NSSize {
    let aspect = img.size.width / img.size.height
    return NSSize(width: height * aspect, height: height)
}

let args = CommandLine.arguments
let img1Path = args.count > 1 ? args[1] : ""
let img2Path = args.count > 2 ? args[2] : ""
let outPath = args.count > 3 ? args[3] : ""
let outW: CGFloat = args.count > 4 ? CGFloat(Double(args[4])!) : 3840
let outH: CGFloat = args.count > 5 ? CGFloat(Double(args[5])!) : 1646

guard let composite = loadImage(img1Path), let phone2 = loadImage(img2Path) else {
    fputs("Failed to load images\n", stderr)
    exit(1)
}

let (phoneLeft, ipad) = splitComposite(composite)
let phoneRight = phone2

let margin: CGFloat = 48
let contentH = outH - margin * 2
let gap: CGFloat = 40

let h1 = scaleToFitHeight(phoneLeft, height: contentH)
let h2 = scaleToFitHeight(ipad, height: contentH)
let h3 = scaleToFitHeight(phoneRight, height: contentH)

let totalW = h1.width + h2.width + h3.width + gap * 2
let scale = min(1, (outW - margin * 2) / totalW)

let s1 = NSSize(width: h1.width * scale, height: h1.height * scale)
let s2 = NSSize(width: h2.width * scale, height: h2.height * scale)
let s3 = NSSize(width: h3.width * scale, height: h3.height * scale)

let r1 = resized(phoneLeft, to: s1)
let r2 = resized(ipad, to: s2)
let r3 = resized(phoneRight, to: s3)

let canvas = NSImage(size: NSSize(width: outW, height: outH))
canvas.lockFocus()
NSColor(red: 0.12, green: 0.14, blue: 0.11, alpha: 1).setFill()
NSBezierPath(rect: NSRect(x: 0, y: 0, width: outW, height: outH)).fill()

let rowW = s1.width + s2.width + s3.width + gap * 2
var x = (outW - rowW) / 2
let y = (outH - s1.height) / 2

for (img, sz) in [(r1, s1), (r2, s2), (r3, s3)] {
    img.draw(in: NSRect(x: x, y: y, width: sz.width, height: sz.height))
    x += sz.width + gap
}
canvas.unlockFocus()

guard let tiff = canvas.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else {
    fputs("Failed to export PNG\n", stderr)
    exit(1)
}
try! png.write(to: URL(fileURLWithPath: outPath))
print("Wrote \(outPath) \(Int(outW))x\(Int(outH)) split composite")