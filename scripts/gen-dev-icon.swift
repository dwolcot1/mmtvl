#!/usr/bin/env swift
// Generates MMTVL/Assets.xcassets/AppIconDev.appiconset from AppIcon.appiconset (M17 L9):
// the app icon with a "DEV" band across the lower third of its rounded shape. MMTVL Dev (the
// Staging configuration) uses it, so the two apps tell apart in the Dock and in Finder.
//
//   swift scripts/gen-dev-icon.swift
//
// Run it again whenever the app icon changes. It finds the repository from its own path, reads
// every PNG AppIcon's Contents.json names, draws the band at each PNG's own pixel size (not a
// downscaled 1024, so "DEV" stays legible at 16 and 32 points), clips it to the icon's shape (the
// source's own alpha, so the soft shadow outside the shape is never painted) and writes the PNGs
// and Contents.json. The output is deterministic: a second run leaves the files byte-identical.

import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

// MARK: - Paths

let scriptURL = URL(fileURLWithPath: #filePath).standardizedFileURL
let repo = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let assets = repo.appendingPathComponent("MMTVL/Assets.xcassets")
let sourceSet = assets.appendingPathComponent("AppIcon.appiconset")
let outputSet = assets.appendingPathComponent("AppIconDev.appiconset")

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("gen-dev-icon: \(message)\n".utf8))
    exit(1)
}

// MARK: - Look

/// The band, as fractions of the icon's 824-point shape on its 1024 canvas (100…924 on each axis).
/// The band's centre sits in the shape's lower third; small sizes get a taller band and bigger
/// letters so "DEV" survives at 16 and 32 pixels.
struct BandLook {
    static let shapeOrigin: CGFloat = 100.0 / 1024.0   // the shape's top-left, a fraction of the canvas
    static let shapeSize: CGFloat = 824.0 / 1024.0

    /// The band's centre, from the shape's top, as a fraction of the shape's height.
    static let centre: CGFloat = 0.80

    /// The band's height as a fraction of the shape's height, by the PNG's pixel size.
    static func height(pixels: Int) -> CGFloat {
        switch pixels {
        case ..<24: return 0.44       // 16 px: the band is most of the lower half
        case ..<48: return 0.36       // 32 px
        case ..<96: return 0.30       // 64 px
        default: return 0.26
        }
    }

    /// The letters' cap height, as a fraction of the band's height.
    static let capHeight: CGFloat = 0.62
    /// Extra space between letters, as a fraction of the font size.
    static let tracking: CGFloat = 0.06

    // Amber band with near-black letters: the usual "not production" signal, and the strongest
    // contrast at tiny sizes. sRGB.
    static let band = (r: 1.0, g: 0.62, b: 0.04, a: 1.0)
    static let bandEdge = (r: 0.0, g: 0.0, b: 0.0, a: 0.28)   // a hairline above and below, 1024 only
    static let text = (r: 0.07, g: 0.07, b: 0.08, a: 1.0)
}

// MARK: - Bitmaps

let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue

func makeContext(_ size: Int) -> CGContext {
    guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                              bytesPerRow: size * 4, space: colorSpace, bitmapInfo: bitmapInfo)
    else { fail("couldn't make a \(size)-pixel bitmap") }
    ctx.interpolationQuality = .high
    ctx.setShouldAntialias(true)
    return ctx
}

func loadPNG(_ url: URL) -> CGImage {
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(src, 0, nil)
    else { fail("couldn't read \(url.lastPathComponent)") }
    return image
}

func pixels(of ctx: CGContext) -> UnsafeMutablePointer<UInt8> {
    guard let data = ctx.data else { fail("bitmap has no data") }
    return data.bindMemory(to: UInt8.self, capacity: ctx.width * ctx.height * 4)
}

// MARK: - Drawing

func color(_ c: (r: Double, g: Double, b: Double, a: Double)) -> CGColor {
    CGColor(colorSpace: colorSpace, components: [c.r, c.g, c.b, c.a])!
}

/// Draws the band and "DEV" into a transparent bitmap of `size` pixels.
func drawBand(_ size: Int) -> CGContext {
    let ctx = makeContext(size)
    let s = CGFloat(size)
    let shapeTop = s * BandLook.shapeOrigin
    let shapeHeight = s * BandLook.shapeSize
    var bandHeight = shapeHeight * BandLook.height(pixels: size)
    // Whole pixels at small sizes, so the band's edges are crisp.
    if size < 96 { bandHeight = bandHeight.rounded() }
    var centreFromTop = shapeTop + shapeHeight * BandLook.centre
    if size < 96 { centreFromTop = (centreFromTop - bandHeight / 2).rounded() + bandHeight / 2 }
    // CoreGraphics' origin is bottom-left.
    let band = CGRect(x: 0, y: s - centreFromTop - bandHeight / 2, width: s, height: bandHeight)

    ctx.setFillColor(color(BandLook.band))
    ctx.fill(band)
    if size >= 512 {
        let hairline = max(1, s / 512)
        ctx.setFillColor(color(BandLook.bandEdge))
        ctx.fill(CGRect(x: 0, y: band.maxY - hairline, width: s, height: hairline))
        ctx.fill(CGRect(x: 0, y: band.minY, width: s, height: hairline))
    }

    // "DEV" in the system font's heaviest weight, sized by cap height, centred on the band.
    let probe = CTFontCreateUIFontForLanguage(.emphasizedSystem, 100, nil)!
    let heavy = CTFontCreateCopyWithAttributes(probe, 100, nil,
        CTFontDescriptorCreateWithAttributes([
            kCTFontTraitsAttribute: [kCTFontWeightTrait: 0.62] as CFDictionary,
        ] as CFDictionary))
    let capPerPoint = CTFontGetCapHeight(heavy) / 100
    var fontSize = bandHeight * BandLook.capHeight / capPerPoint
    let maxWidth = shapeHeight * 0.78
    func line(_ pt: CGFloat) -> (CTLine, CTFont) {
        let font = CTFontCreateCopyWithAttributes(heavy, pt, nil, nil)
        let attrs: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: color(BandLook.text),
            kCTKernAttributeName: pt * BandLook.tracking,
        ]
        let text = CFAttributedStringCreate(nil, "DEV" as CFString, attrs as CFDictionary)!
        return (CTLineCreateWithAttributedString(text), font)
    }
    var (textLine, font) = line(fontSize)
    // Never wider than the shape's middle.
    let width0 = CTLineGetTypographicBounds(textLine, nil, nil, nil) - Double(fontSize * BandLook.tracking)
    if CGFloat(width0) > maxWidth {
        fontSize *= maxWidth / CGFloat(width0)
        (textLine, font) = line(fontSize)
    }
    // Centre the ink, not the advance: glyph bounds without the trailing kern.
    let ink = CTLineGetImageBounds(textLine, ctx)
    let capHeight = CTFontGetCapHeight(font)
    var x = (s - ink.width) / 2 - ink.minX
    var y = band.midY - capHeight / 2
    if size < 96 { x = x.rounded(); y = y.rounded() }
    ctx.textPosition = CGPoint(x: x, y: y)
    CTLineDraw(textLine, ctx)
    return ctx
}

/// The source icon with the band over it, the band kept to the icon's opaque shape.
func devIcon(from source: CGImage) -> CGImage {
    let size = source.width
    guard source.height == size else { fail("\(size)×\(source.height) isn't square") }
    let base = makeContext(size)
    base.draw(source, in: CGRect(x: 0, y: 0, width: size, height: size))
    let band = drawBand(size)
    let dst = pixels(of: base), top = pixels(of: band)
    for i in 0..<(size * size) {
        let p = i * 4
        // The shape is opaque; its soft shadow never goes above about 25 %. Ramp from 50 % to
        // opaque so the band follows the shape's anti-aliased edge and never paints the shadow.
        let a = Int(dst[p + 3])
        let mask = a <= 128 ? 0 : (a >= 255 ? 255 : (a - 128) * 255 / 127)
        if mask == 0 || top[p + 3] == 0 { continue }
        // Band pixel scaled by the mask (premultiplied), then source-over.
        var c = [Int](repeating: 0, count: 4)
        for k in 0..<4 { c[k] = (Int(top[p + k]) * mask + 127) / 255 }
        let inv = 255 - c[3]
        for k in 0..<4 { dst[p + k] = UInt8(c[k] + (Int(dst[p + k]) * inv + 127) / 255) }
    }
    guard let image = base.makeImage() else { fail("couldn't finish a \(size)-pixel icon") }
    return image
}

func writePNG(_ image: CGImage, to url: URL) {
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { fail("couldn't write \(url.lastPathComponent)") }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fail("couldn't write \(url.lastPathComponent)") }
}

// MARK: - Main

struct Contents: Codable {
    struct Image: Codable { let filename: String?; let idiom: String; let scale: String; let size: String }
    struct Info: Codable { let author: String; let version: Int }
    let images: [Image]
    let info: Info
}

let contentsURL = sourceSet.appendingPathComponent("Contents.json")
guard let contentsData = try? Data(contentsOf: contentsURL),
      let contents = try? JSONDecoder().decode(Contents.self, from: contentsData)
else { fail("couldn't read \(contentsURL.path)") }

try? FileManager.default.createDirectory(at: outputSet, withIntermediateDirectories: true)
// The same Contents.json: the same file names, sizes and scales as AppIcon.
do { try contentsData.write(to: outputSet.appendingPathComponent("Contents.json")) }
catch { fail("couldn't write Contents.json: \(error)") }

var written = 0
for entry in contents.images {
    guard let name = entry.filename else { continue }
    let image = loadPNG(sourceSet.appendingPathComponent(name))
    writePNG(devIcon(from: image), to: outputSet.appendingPathComponent(name))
    written += 1
}
print("gen-dev-icon: wrote \(written) PNGs to \(outputSet.path)")
