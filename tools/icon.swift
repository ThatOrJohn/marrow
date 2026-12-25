// Draws Marrow's icon, a sound inside a bone, at every size macOS wants: swift tools/icon.swift OUT.iconset
import AppKit

func color(_ rgb: UInt32) -> CGColor {
  CGColor(srgbRed: CGFloat(rgb >> 16 & 255) / 255, green: CGFloat(rgb >> 8 & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: 1)
}

func draw(_ size: Int) -> Data {
  let c = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  // Everything below is on Apple's grid of 1024, where the tile is 824 wide.
  c.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
  c.setFillColor(color(0x1F2126))
  c.addPath(CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 185, cornerHeight: 185, transform: nil))
  c.fillPath()
  func disc(_ r: CGFloat, _ rgb: UInt32) {
    c.setFillColor(color(rgb))
    c.fillEllipse(in: CGRect(x: 512 - r, y: 512 - r, width: r * 2, height: r * 2))
  }
  disc(318, 0xF3E9D8)
  disc(236, 0xC8323C)
  c.setFillColor(color(0xF3E9D8))
  for (i, h) in [110.0, 220, 310, 170, 90].enumerated() {
    let x = 512 + CGFloat(i - 2) * 72 - 20
    c.addPath(CGPath(roundedRect: CGRect(x: x, y: 512 - h / 2, width: 40, height: h), cornerWidth: 20, cornerHeight: 20, transform: nil))
  }
  c.fillPath()
  return NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
}

let out = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
  try draw(points).write(to: out.appendingPathComponent("icon_\(points)x\(points).png"))
  try draw(points * 2).write(to: out.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}
