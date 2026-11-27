// Draws DaySync's original app icon and launch logo with Core Graphics (no external artwork).
// Usage: swift scripts/make_icon.swift   (writes into projet/DaySync/Assets.xcassets)
// Motif: a focus-timer ring with a checkmark (tasks + focus) and a crescent moon (sleep).
import AppKit

let assets = URL(fileURLWithPath: "projet/DaySync/Assets.xcassets")

/// White glyph on a transparent square of `size` pixels.
func glyph(size: Int) -> CGImage {
    let s = CGFloat(size)
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setStrokeColor(.white)
    ctx.setFillColor(.white)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // Timer ring, open at the top right where the moon sits.
    ctx.setLineWidth(s * 0.065)
    ctx.addArc(center: CGPoint(x: s * 0.47, y: s * 0.47), radius: s * 0.27,
               startAngle: .pi * 0.42, endAngle: .pi * 0.08, clockwise: false)
    ctx.strokePath()

    // Checkmark inside the ring.
    ctx.setLineWidth(s * 0.075)
    ctx.move(to: CGPoint(x: s * 0.35, y: s * 0.48))
    ctx.addLine(to: CGPoint(x: s * 0.44, y: s * 0.38))
    ctx.addLine(to: CGPoint(x: s * 0.60, y: s * 0.57))
    ctx.strokePath()

    // Crescent moon: a full disc, then a smaller offset disc erased from it.
    ctx.addEllipse(in: CGRect(x: s * 0.66, y: s * 0.66, width: s * 0.20, height: s * 0.20))
    ctx.fillPath()
    ctx.setBlendMode(.clear)
    ctx.addEllipse(in: CGRect(x: s * 0.715, y: s * 0.71, width: s * 0.17, height: s * 0.17))
    ctx.fillPath()
    return ctx.makeImage()!
}

/// Opaque 1024 px icon: diagonal indigo → teal gradient with the glyph on top (no alpha channel).
func icon() -> CGImage {
    let size = 1024
    let s = CGFloat(size)
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    let colors = [CGColor(srgbRed: 0.24, green: 0.20, blue: 0.62, alpha: 1),
                  CGColor(srgbRed: 0.06, green: 0.55, blue: 0.62, alpha: 1)] as CFArray
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: colors, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: s), end: CGPoint(x: s, y: 0), options: [])
    ctx.draw(glyph(size: size), in: CGRect(x: 0, y: 0, width: s, height: s))
    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, to url: URL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let rep = NSBitmapImageRep(cgImage: image)
    try rep.representation(using: .png, properties: [:])!.write(to: url)
}

func writeJSON(_ text: String, to url: URL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try text.write(to: url, atomically: true, encoding: .utf8)
}

try writeJSON(#"{ "info" : { "author" : "xcode", "version" : 1 } }"#, to: assets.appendingPathComponent("Contents.json"))

let iconSet = assets.appendingPathComponent("AppIcon.appiconset")
try writePNG(icon(), to: iconSet.appendingPathComponent("AppIcon.png"))
try writeJSON("""
{
  "images" : [ { "filename" : "AppIcon.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" } ],
  "info" : { "author" : "xcode", "version" : 1 }
}
""", to: iconSet.appendingPathComponent("Contents.json"))

let logoSet = assets.appendingPathComponent("LaunchLogo.imageset")
for (scale, pixels) in [(1, 160), (2, 320), (3, 480)] {
    try writePNG(glyph(size: pixels), to: logoSet.appendingPathComponent("LaunchLogo@\(scale)x.png"))
}
try writeJSON("""
{
  "images" : [
    { "filename" : "LaunchLogo@1x.png", "idiom" : "universal", "scale" : "1x" },
    { "filename" : "LaunchLogo@2x.png", "idiom" : "universal", "scale" : "2x" },
    { "filename" : "LaunchLogo@3x.png", "idiom" : "universal", "scale" : "3x" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
""", to: logoSet.appendingPathComponent("Contents.json"))

// Launch background: the gradient's indigo, slightly darker in dark mode.
try writeJSON("""
{
  "colors" : [
    { "color" : { "color-space" : "srgb", "components" : { "alpha" : "1.000", "red" : "0.240", "green" : "0.200", "blue" : "0.620" } }, "idiom" : "universal" },
    { "appearances" : [ { "appearance" : "luminosity", "value" : "dark" } ],
      "color" : { "color-space" : "srgb", "components" : { "alpha" : "1.000", "red" : "0.150", "green" : "0.120", "blue" : "0.420" } }, "idiom" : "universal" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
""", to: assets.appendingPathComponent("LaunchBackground.colorset/Contents.json"))
print("Assets written to \(assets.path)")
