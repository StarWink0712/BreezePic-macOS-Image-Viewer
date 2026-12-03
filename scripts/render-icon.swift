import AppKit
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
let assets = root.appendingPathComponent("BreezePic/Assets.xcassets/AppIcon.appiconset")

func color(_ hex: UInt32) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 255) / 255,
        green: CGFloat((hex >> 8) & 255) / 255,
        blue: CGFloat(hex & 255) / 255,
        alpha: 1
    )
}

func roundedRect(_ rect: CGRect, radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func renderIcon(size: Int, to url: URL) throws {
    let context = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    let scale = CGFloat(size) / 1024
    context.scaleBy(x: scale, y: scale)

    let tile = roundedRect(CGRect(x: 80, y: 80, width: 864, height: 864), radius: 194)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -12), blur: 24, color: color(0x000000).copy(alpha: 0.16))
    context.addPath(tile)
    context.setFillColor(color(0xE6D6BC))
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(tile)
    context.clip()
    let gradient = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [color(0xF6E9D6), color(0xD9C7AB)] as CFArray,
        locations: [0, 1]
    )!
    context.drawLinearGradient(
        gradient, start: CGPoint(x: 80, y: 944), end: CGPoint(x: 944, y: 80), options: []
    )
    context.restoreGState()

    context.translateBy(x: 512, y: 512)
    context.rotate(by: 7 * .pi / 180)
    let frame = roundedRect(CGRect(x: -240, y: -278, width: 480, height: 548), radius: 48)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -12), blur: 22, color: color(0x292B24).copy(alpha: 0.24))
    context.addPath(frame)
    context.setFillColor(color(0x343D38))
    context.fillPath()
    context.restoreGState()

    context.addPath(roundedRect(CGRect(x: -186, y: -142, width: 372, height: 358), radius: 16))
    context.setFillColor(color(0xE3D6BE))
    context.fillPath()
    context.setFillColor(color(0xB27549))
    context.fillEllipse(in: CGRect(x: 70, y: 83, width: 108, height: 108))

    let image = context.makeImage()!
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        throw NSError(domain: "BreezePicIcon", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not write \(url.path)"])
    }
}

let variants: [(String, Int)] = [
    ("16", 16), ("16@2x", 32), ("32", 32), ("32@2x", 64),
    ("128", 128), ("128@2x", 256), ("256", 256), ("256@2x", 512),
    ("512", 512), ("512@2x", 1024)
]
for (name, size) in variants {
    try renderIcon(size: size, to: assets.appendingPathComponent("BreezePicIcon-\(name).png"))
}
try renderIcon(size: 1024, to: root.appendingPathComponent("BreezePic/Brand/BreezePicIconSource-1024.png"))
print("Updated the paper icon and all macOS icon sizes.")
