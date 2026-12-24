// Draws the app icon at every size macOS needs.
// Usage: swift scripts/make-icon.swift BehaveApp/Behave/Assets.xcassets/AppIcon.appiconset
import AppKit

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1) }

func drawIcon(in context: CGContext) {
    // Coordinates are on a 1024-point canvas, with the standard 100-point margin.
    let tile = CGPath(
        roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
        cornerWidth: 185, cornerHeight: 185, transform: nil
    )
    context.saveGState()
    context.addPath(tile)
    context.clip()
    let gradient = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [color(0.24, 0.76, 0.45), color(0.05, 0.42, 0.24)] as CFArray,
        locations: [0, 1]
    )!
    context.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
    context.restoreGState()

    // Speech bubble
    context.setFillColor(color(1, 1, 1))
    context.addPath(CGPath(
        roundedRect: CGRect(x: 232, y: 372, width: 560, height: 380),
        cornerWidth: 120, cornerHeight: 120, transform: nil
    ))
    context.fillPath()
    context.move(to: CGPoint(x: 340, y: 420))
    context.addLine(to: CGPoint(x: 340, y: 262))
    context.addLine(to: CGPoint(x: 510, y: 390))
    context.closePath()
    context.fillPath()

    // Check mark
    context.setStrokeColor(color(0.07, 0.50, 0.28))
    context.setLineWidth(64)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.move(to: CGPoint(x: 398, y: 562))
    context.addLine(to: CGPoint(x: 482, y: 478))
    context.addLine(to: CGPoint(x: 630, y: 640))
    context.strokePath()
}

guard CommandLine.arguments.count == 2 else { fatalError("Pass the path of the .appiconset folder") }
let folder = URL(fileURLWithPath: CommandLine.arguments[1])

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let context = CGContext(
            data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
        drawIcon(in: context)
        let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
        try png.write(to: folder.appendingPathComponent("icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"))
    }
}
