import AppKit
import CoreGraphics
import Foundation
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let target = root.appending(path: "App/Assets.xcassets/AppIcon.appiconset")
let n = 1024
let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
func shade(_ hex: UInt32) -> CGColor {
    let components: [CGFloat] = [16, 8, 0].map { CGFloat((hex >> $0) & 255) / 255 }
    return CGColor(srgbRed: components[0], green: components[1], blue: components[2], alpha: 1)
}
func render(_ light: UInt32, _ dark: UInt32, _ paper: UInt32, _ ink: UInt32, name: String) throws {
    let ctx = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                        space: rgb, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.translateBy(x: 0, y: CGFloat(n)); ctx.scaleBy(x: 1, y: -1)
    let gradient = CGGradient(colorsSpace: rgb, colors: [shade(light), shade(dark)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 120, y: 40), end: CGPoint(x: 910, y: 1040), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    func path(_ points: [CGPoint], _ hex: UInt32) {
        ctx.setFillColor(shade(hex)); ctx.beginPath(); ctx.addLines(between: points); ctx.closePath(); ctx.fillPath()
    }
    func pts(_ pairs: [(CGFloat, CGFloat)]) -> [CGPoint] { pairs.map { CGPoint(x: $0.0, y: $0.1) } }
    path(pts([(256,178),(612,178),(768,334),(768,846),(256,846)]), paper)
    path(pts([(614,207),(739,332),(614,332)]), ink)
    ctx.setFillColor(shade(ink))
    // Three text lines and a caret with wide caps; both read at home-screen size.
    for bar in [CGRect(x: 364,y: 413,width: 284,height: 43), CGRect(x: 364,y: 519,width: 221,height: 43), CGRect(x: 364,y: 625,width: 145,height: 43)] {
        ctx.fill(bar)
    }
    for piece in [CGRect(x: 575,y: 611,width: 88,height: 24), CGRect(x: 606,y: 611,width: 26,height: 110), CGRect(x: 575,y: 697,width: 88,height: 24)] {
        ctx.fill(piece)
    }
    let out = target.appending(path: name + ".png")
    let png = CGImageDestinationCreateWithURL(out as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(png, ctx.makeImage()!, nil)
    guard CGImageDestinationFinalize(png) else { throw CocoaError(.fileWriteUnknown) }
}
try render(0x375fdd, 0x233fb0, 0xfaf9ff, 0x2b4ec8, name: "FolikText-AppIcon")
try render(0x202d5e, 0x10172c, 0xc5d3ff, 0x263c85, name: "FolikText-AppIcon-Dark")
try render(0x272727, 0x161616, 0xf3f3f3, 0x242424, name: "FolikText-AppIcon-Tinted")
