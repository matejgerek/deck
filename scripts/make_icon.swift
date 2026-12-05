// Draws Deck's app icon into the PNGs of an .iconset:
//   swiftc scripts/make_icon.swift -o build/make_icon && build/make_icon build/AppIcon.iconset
import AppKit

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: make_icon <output.iconset>\n".utf8))
    exit(2)
}
let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
}

func squircle(in rect: CGRect, exponent: CGFloat = 5, steps: Int = 720) -> CGPath {
    let path = CGMutablePath()
    for step in 0..<steps {
        let angle = CGFloat(step) / CGFloat(steps) * 2 * .pi
        let (cosine, sine) = (cos(angle), sin(angle))
        let point = CGPoint(
            x: rect.midX + rect.width / 2 * copysign(pow(abs(cosine), 2 / exponent), cosine),
            y: rect.midY + rect.height / 2 * copysign(pow(abs(sine), 2 / exponent), sine)
        )
        if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
    }
    path.closeSubpath()
    return path
}

func drawIcon(in context: CGContext) {
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = squircle(in: body)
    let top = color(0.17, 0.20, 0.27)
    let bottom = color(0.08, 0.09, 0.12)

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: color(0, 0, 0, 0.32))
    context.addPath(shape)
    context.setFillColor(bottom)
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(shape)
    context.clip()
    if let fill = CGGradient(colorsSpace: nil, colors: [top, bottom] as CFArray, locations: [0, 1]) {
        context.drawLinearGradient(fill, start: CGPoint(x: 512, y: body.maxY), end: CGPoint(x: 512, y: body.minY), options: [])
    }

    let cards: [(CGFloat, CGColor)] = [
        (560, color(0.62, 0.73, 1.00, 0.35)),
        (470, color(0.62, 0.73, 1.00, 0.65)),
        (380, color(0.93, 0.94, 0.96)),
    ]
    for (index, card) in cards.enumerated() {
        let inset = CGFloat(2 - index) * 40
        let rect = CGRect(x: 250 + inset, y: card.0 - 120, width: 524 - inset * 2, height: 240)
        context.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: color(0, 0, 0, 0.30))
        context.addPath(CGPath(roundedRect: rect, cornerWidth: 56, cornerHeight: 56, transform: nil))
        context.setFillColor(card.1)
        context.fillPath()
    }
    context.setShadow(offset: .zero, blur: 0, color: nil)
    context.setFillColor(color(0.43, 0.61, 1.00))
    context.fillEllipse(in: CGRect(x: 318, y: 350, width: 60, height: 60))
    context.setFillColor(color(0.55, 0.58, 0.63))
    context.addPath(CGPath(roundedRect: CGRect(x: 410, y: 362, width: 280, height: 36), cornerWidth: 18, cornerHeight: 18, transform: nil))
    context.fillPath()
    context.restoreGState()

    context.addPath(shape)
    context.setStrokeColor(color(1, 1, 1, 0.10))
    context.setLineWidth(2)
    context.strokePath()
}

let sizes: [(pixels: Int, name: String)] = [
    (16, "16x16"), (32, "16x16@2x"), (32, "32x32"), (64, "32x32@2x"), (128, "128x128"),
    (256, "128x128@2x"), (256, "256x256"), (512, "256x256@2x"), (512, "512x512"), (1024, "512x512@2x"),
]

for (pixels, name) in sizes {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ), let graphics = NSGraphicsContext(bitmapImageRep: rep) else {
        FileHandle.standardError.write(Data("Could not create a \(pixels)px bitmap\n".utf8))
        exit(1)
    }
    let context = graphics.cgContext
    context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    drawIcon(in: context)
    graphics.flushGraphics()
    guard let png = rep.representation(using: .png, properties: [:]) else {
        FileHandle.standardError.write(Data("Could not encode PNG\n".utf8))
        exit(1)
    }
    try png.write(to: output.appending(path: "icon_\(name).png"))
}
