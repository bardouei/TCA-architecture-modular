import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
let context = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8,
    bytesPerRow: size * 4, space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
)!
func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat, alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
}
func rounded(_ rect: CGRect, radius: CGFloat, fill: CGColor) {
    context.setFillColor(fill)
    context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    context.fillPath()
}
let gradient = CGGradient(
    colorsSpace: colorSpace,
    colors: [color(0.035, 0.14, 0.30), color(0.10, 0.34, 0.69), color(0.16, 0.46, 0.78)] as CFArray,
    locations: [0, 0.61, 1]
)!
context.drawLinearGradient(
    gradient, start: CGPoint(x: 70, y: 15), end: CGPoint(x: 970, y: 1010),
    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
)
rounded(CGRect(x: 280, y: 225, width: 410, height: 496), radius: 65, fill: color(0.38, 0.64, 0.96))
context.saveGState()
context.setShadow(offset: CGSize(width: 0, height: -13), blur: 38, color: color(0.02, 0.10, 0.22, alpha: 0.54))
rounded(CGRect(x: 335, y: 275, width: 410, height: 496), radius: 65, fill: color(0.93, 0.97, 1))
context.restoreGState()
rounded(CGRect(x: 404, y: 621, width: 110, height: 71), radius: 24, fill: color(0.11, 0.38, 0.77))
rounded(CGRect(x: 404, y: 536, width: 258, height: 32), radius: 16, fill: color(0.13, 0.31, 0.56))
rounded(CGRect(x: 404, y: 467, width: 258, height: 32), radius: 16, fill: color(0.22, 0.44, 0.71))
rounded(CGRect(x: 404, y: 398, width: 178, height: 32), radius: 16, fill: color(0.22, 0.44, 0.71))

let url = URL(fileURLWithPath: CommandLine.arguments[1])
let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(destination, context.makeImage()!, nil)
precondition(CGImageDestinationFinalize(destination))
