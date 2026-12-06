// Convert DDS textures to KTX 1.1 files holding ETC2 with a full mip chain, for the Apple TV: GL ES 3.0 reads ETC2
// natively (it's a required format), while DXT gets unpacked to RGBA by gl4es (4 bytes per pixel).
// Opaque textures -> GL_COMPRESSED_RGB8_ETC2 (0.5 bytes/pixel); any alpha -> GL_COMPRESSED_RGBA8_ETC2_EAC (1 byte/pixel).
// Compression by etcpak (github.com/wolfpld/etcpak, BSD-3) through tools/etc2/etc2shim.
// Mips are box-filtered from the top level on straight (non-premultiplied) RGBA, so alpha-tested edges keep their colour.
//
// build: see tools/build-dds2ktx.sh
// usage: dds2ktx <in dir> <out dir> [--check]   (converts .dds, .tga and .bmp)
// Every input gets a .ktx, so data-folder order keeps working (OpenMW prefers a .ktx over a .dds anywhere): textures whose
// ETC2 round trip is off by more than 5/255 on average, and the menu frame pieces (menu_*, a few pixels wide, must stay
// exact), are written as uncompressed RGBA8 KTX instead (lossless; same memory as gl4es unpacking a DDS).
// --check reports the round-trip numbers (written to <out dir>-check.tsv).
import Foundation
import ImageIO

let args = CommandLine.arguments
// resolve symlinks (e.g. /var -> /private/var) so the enumerator's paths and inDir share a prefix
let inDir = URL(fileURLWithPath: args[1]).resolvingSymlinksInPath(), outDir = URL(fileURLWithPath: args[2])
let check = args.contains("--check")
let GL_COMPRESSED_RGB8_ETC2: UInt32 = 0x9274, GL_COMPRESSED_RGBA8_ETC2_EAC: UInt32 = 0x9278
let GL_RGB: UInt32 = 0x1907, GL_RGBA: UInt32 = 0x1908, GL_RGBA8: UInt32 = 0x8058, GL_UNSIGNED_BYTE: UInt32 = 0x1401

func rgba(_ img: CGImage) -> [UInt8]? {
    // straight RGBA8, top row first
    let w = img.width, h = img.height
    var buf = [UInt8](repeating: 0, count: w * h * 4)
    if img.bitsPerComponent == 8, img.bitsPerPixel == 32, img.alphaInfo == .last || img.alphaInfo == .noneSkipLast,
       img.bitmapInfo.rawValue & CGBitmapInfo.byteOrderMask.rawValue == 0,
       let data = img.dataProvider?.data, let p = CFDataGetBytePtr(data) {
        let bpr = img.bytesPerRow
        for y in 0..<h { for x in 0..<w * 4 { buf[y * w * 4 + x] = p[y * bpr + x] } }
        if img.alphaInfo == .noneSkipLast { for i in stride(from: 3, to: buf.count, by: 4) { buf[i] = 255 } }
        return buf
    }
    // anything else: let CoreGraphics convert (premultiplied), then unpremultiply
    guard let ctx = CGContext(data: &buf, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
    for i in stride(from: 0, to: buf.count, by: 4) where buf[i + 3] != 0 && buf[i + 3] != 255 {
        let a = Int(buf[i + 3]); for c in 0..<3 { buf[i + c] = UInt8(min(255, Int(buf[i + c]) * 255 / a)) }
    }
    return buf
}

func half(_ src: [UInt8], _ w: Int, _ h: Int) -> ([UInt8], Int, Int) {
    let nw = max(1, w / 2), nh = max(1, h / 2)
    var out = [UInt8](repeating: 0, count: nw * nh * 4)
    for y in 0..<nh { for x in 0..<nw { for c in 0..<4 {
        var s = 0, n = 0
        for dy in 0..<(h > 1 ? 2 : 1) { for dx in 0..<(w > 1 ? 2 : 1) { s += Int(src[((y * 2 + dy) * w + x * 2 + dx) * 4 + c]); n += 1 } }
        out[(y * nw + x) * 4 + c] = UInt8((s + n / 2) / n)
    } } }
    return (out, nw, nh)
}

func blockBytes(_ w: Int, _ h: Int, _ alpha: Bool) -> Int { ((w + 3) / 4) * ((h + 3) / 4) * (alpha ? 16 : 8) }

func etc2(_ px: [UInt8], _ w: Int, _ h: Int, _ alpha: Bool) -> Data {
    var out = [UInt8](repeating: 0, count: blockBytes(w, h, alpha))
    etc2_compress(px, Int32(w), Int32(h), alpha ? 1 : 0, &out)
    return Data(out)
}

func le(_ v: UInt32) -> Data { var x = v.littleEndian; return Data(bytes: &x, count: 4) }

func ktx(_ levels: [Data], _ w: Int, _ h: Int, _ alpha: Bool, raw: Bool = false) -> Data {
    var d = Data([0xAB, 0x4B, 0x54, 0x58, 0x20, 0x31, 0x31, 0xBB, 0x0D, 0x0A, 0x1A, 0x0A])
    // top row first, as in DDS (OpenMW won't flip compressed non-DXT textures)
    let kv = "KTXorientation\0S=r,T=d\0"
    var kvData = le(UInt32(kv.utf8.count)) + Data(kv.utf8)
    while kvData.count % 4 != 0 { kvData.append(0) }
    let fmt = alpha ? GL_COMPRESSED_RGBA8_ETC2_EAC : GL_COMPRESSED_RGB8_ETC2
    let header: [UInt32] = raw
        ? [0x04030201, GL_UNSIGNED_BYTE, 1, GL_RGBA, GL_RGBA8, GL_RGBA, UInt32(w), UInt32(h), 0, 0, 1, UInt32(levels.count), UInt32(kvData.count)]
        : [0x04030201, 0, 1, 0, fmt, alpha ? GL_RGBA : GL_RGB, UInt32(w), UInt32(h), 0, 0, 1, UInt32(levels.count), UInt32(kvData.count)]
    for v in header { d += le(v) }
    d += kvData
    for l in levels { d += le(UInt32(l.count)); d += l; while d.count % 4 != 0 { d.append(0) } }
    return d
}

func decodeCheck(_ blocks: Data, _ w: Int, _ h: Int, _ alpha: Bool, _ ref: [UInt8]) -> (Double, Int) {
    var px = [UInt8](repeating: 0, count: w * h * 4)
    let b = [UInt8](blocks)
    etc2_decode(b, Int32(w), Int32(h), alpha ? 1 : 0, &px)
    var sum = 0, mx = 0, n = 0
    for i in 0..<px.count {
        if i % 4 == 3 { if !alpha { continue } } else if ref[i - i % 4 + 3] == 0 { continue }  // colour under alpha 0 is invisible
        let dd = abs(Int(px[i]) - Int(ref[i])); sum += dd; mx = max(mx, dd); n += 1
    }
    return (n > 0 ? Double(sum) / Double(n) : 0, mx)
}

let fm = FileManager.default
var done = 0, failed: [String] = [], results: [(String, Double, Int)] = []
var inBytes = 0, outBytes = 0, withAlpha = 0, rawCount = 0
let files = (fm.enumerator(at: inDir, includingPropertiesForKeys: nil)?.allObjects as? [URL] ?? [])
    .filter { ["dds", "tga", "bmp"].contains($0.pathExtension.lowercased()) }.sorted { $0.path < $1.path }
for f in files {
    autoreleasepool {
        let rel = String(f.resolvingSymlinksInPath().path.dropFirst(inDir.path.count + 1))
        let out = outDir.appendingPathComponent((rel as NSString).deletingPathExtension + ".ktx")
        guard let src = CGImageSourceCreateWithURL(f as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil),
              var px = rgba(img) else { failed.append(rel + " (read)"); return }
        // Morrowind (and OpenMW, imagemanager.cpp) ignores the alpha of 16-bit TGAs with 1-bit alpha
        if f.pathExtension.lowercased() == "tga", let h = try? FileHandle(forReadingFrom: f), let hd = try? h.read(upToCount: 18), hd.count == 18 {
            let type = Int(hd[2]), depth = (type == 1 || type == 9) ? Int(hd[7]) : Int(hd[16])
            if depth == 16 && (hd[17] & 0x0F) == 1 { for i in stride(from: 3, to: px.count, by: 4) { px[i] = 255 } }
            try? h.close()
        }
        var alpha = false
        for i in stride(from: 3, to: px.count, by: 4) where px[i] != 255 { alpha = true; break }
        let top = px
        let topBlocks = etc2(px, img.width, img.height, alpha)
        let (mean, mx) = decodeCheck(topBlocks, img.width, img.height, alpha, top)
        let raw = mean > 5 || (f.lastPathComponent.lowercased().hasPrefix("menu_"))
        var w = img.width, h = img.height
        var levels: [Data] = []
        while true {
            levels.append(raw ? Data(px) : (levels.isEmpty ? topBlocks : etc2(px, w, h, alpha)))
            if w == 1 && h == 1 { break }
            (px, w, h) = half(px, w, h)
        }
        try? fm.createDirectory(at: out.deletingLastPathComponent(), withIntermediateDirectories: true)
        let k = ktx(levels, img.width, img.height, alpha, raw: raw)
        if raw { rawCount += 1 }
        do { try k.write(to: out) } catch { failed.append(rel + " (write)"); return }
        inBytes += (try? fm.attributesOfItem(atPath: f.path)[.size] as? Int) ?? 0
        outBytes += k.count
        if alpha { withAlpha += 1 }
        if check { results.append((rel + (raw ? " (kept uncompressed)" : ""), mean, mx)) }
        done += 1
        if done % 500 == 0 { print("...", done) }
    }
}
print("converted \(done) of \(files.count) (\(withAlpha) with alpha, \(rawCount) kept uncompressed); in \(inBytes / 1_000_000) MB -> KTX \(outBytes / 1_000_000) MB")
for f in failed { print("FAILED", f) }
if check {
    results.sort { $0.1 > $1.1 }
    let avg = results.map { $0.1 }.reduce(0, +) / Double(max(1, results.count))
    print(String(format: "round trip: average mean difference %.2f (0-255 scale)", avg))
    for (n, m, x) in results.prefix(12) { print(String(format: "  %.2f mean, %d max  %@", m, x, n)) }
    // every file's numbers, worst first, next to the output folder
    let report = results.map { String(format: "%.2f\t%d\t%@", $0.1, $0.2, $0.0) }.joined(separator: "\n") + "\n"
    try? report.write(to: outDir.deletingLastPathComponent().appendingPathComponent(outDir.lastPathComponent + "-check.tsv"), atomically: true, encoding: .utf8)
}
