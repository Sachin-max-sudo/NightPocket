import Foundation
import CoreGraphics
import ImageIO

// A single ICNS file containing the standard PNG-backed 1x and 2x representations.
// Encoding it directly avoids a dependency on a running desktop session.
func chunk(_ type: String, _ payload: Data) -> Data {
    precondition(type.utf8.count == 4)
    var data = Data(type.utf8)
    var size = UInt32(payload.count + 8).bigEndian
    withUnsafeBytes(of: &size) { data.append(contentsOf: $0) }
    data.append(payload)
    return data
}

enum IconError: Error { case badSource, resizeFailed, pngFailed }

func scaledPNG(_ image: CGImage, size: Int) throws -> Data {
    guard let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
        bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { throw IconError.resizeFailed }
    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
    let output = NSMutableData()
    guard let resized = context.makeImage(),
          let destination = CGImageDestinationCreateWithData(output, "public.png" as CFString, 1, nil)
          else { throw IconError.pngFailed }
    CGImageDestinationAddImage(destination, resized, nil)
    guard CGImageDestinationFinalize(destination) else { throw IconError.pngFailed }
    return output as Data
}

let input = URL(fileURLWithPath: CommandLine.arguments[1])
let target = URL(fileURLWithPath: CommandLine.arguments[2])
guard let source = CGImageSourceCreateWithURL(input as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { throw IconError.badSource }
let sizes = [("icp4", 16), ("icp5", 32), ("ic07", 128), ("ic08", 256), ("ic09", 512),
             ("ic11", 32), ("ic12", 64), ("ic13", 256), ("ic14", 512), ("ic10", 1024)]
var representations = Data()
for (type, size) in sizes {
    representations.append(chunk(type, try scaledPNG(image, size: size)))
}
try chunk("icns", representations).write(to: target, options: .atomic)
