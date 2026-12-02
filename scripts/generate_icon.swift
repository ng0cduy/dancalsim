#!/usr/bin/env swift
import Foundation
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "dist/AppIcon.iconset"
let fm = FileManager.default
try? fm.removeItem(atPath: outDir)
try fm.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func renderIcon(size: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: size, height: size)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let s = CGFloat(size)
    let pad = s * 0.08
    let bodyRect = NSRect(x: pad, y: pad, width: s - 2 * pad, height: s - 2 * pad)

    // macOS Squircle rounded body (Pearl White-Silver)
    let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: s * 0.20, yRadius: s * 0.20)
    let bodyGrad = NSGradient(
        starting: NSColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 1.0),
        ending: NSColor(red: 0.84, green: 0.89, blue: 0.95, alpha: 1.0)
    )!
    bodyGrad.draw(in: bodyPath, angle: -90)

    NSColor(red: 0.13, green: 0.44, blue: 0.78, alpha: 0.35).setStroke()
    bodyPath.lineWidth = max(1.0, s * 0.015)
    bodyPath.stroke()

    // LCD Screen (top section)
    let lcdRect = NSRect(
        x: bodyRect.minX + bodyRect.width * 0.11,
        y: bodyRect.maxY - bodyRect.height * 0.42,
        width: bodyRect.width * 0.78,
        height: bodyRect.height * 0.30
    )
    let lcdPath = NSBezierPath(roundedRect: lcdRect, xRadius: s * 0.04, yRadius: s * 0.04)
    NSColor(red: 0.79, green: 0.85, blue: 0.80, alpha: 1.0).setFill()
    lcdPath.fill()
    NSColor(red: 0.12, green: 0.18, blue: 0.24, alpha: 0.85).setStroke()
    lcdPath.lineWidth = max(1.0, s * 0.014)
    lcdPath.stroke()

    // Sine curve inside LCD (TI-Graph signature)
    let curve = NSBezierPath()
    let steps = 40
    for i in 0...steps {
        let t = CGFloat(i) / CGFloat(steps)
        let px = lcdRect.minX + lcdRect.width * (0.08 + 0.84 * t)
        let py = lcdRect.midY + sin(t * .pi * 2.0) * (lcdRect.height * 0.30)
        if i == 0 { curve.move(to: NSPoint(x: px, y: py)) } else { curve.line(to: NSPoint(x: px, y: py)) }
    }
    NSColor(red: 0.10, green: 0.38, blue: 0.76, alpha: 1.0).setStroke()
    curve.lineWidth = max(1.5, s * 0.022)
    curve.lineCapStyle = .round
    curve.stroke()

    // 3x3 Blue Keys Grid (Vinacal 570ES signature)
    let gridX = bodyRect.minX + bodyRect.width * 0.11
    let gridY = bodyRect.minY + bodyRect.height * 0.10
    let gridW = bodyRect.width * 0.78
    let gridH = bodyRect.height * 0.40
    let gap = s * 0.028
    let cellW = (gridW - gap * 3) / 4.0
    let cellH = (gridH - gap * 2) / 3.0

    for row in 0..<3 {
        for col in 0..<4 {
            let rx = gridX + CGFloat(col) * (cellW + gap)
            let ry = gridY + CGFloat(row) * (cellH + gap)
            let kr = NSRect(x: rx, y: ry, width: cellW, height: cellH)
            let kp = NSBezierPath(roundedRect: kr, xRadius: s * 0.03, yRadius: s * 0.03)
            if row == 0 && col == 3 {
                // "=" key deep accent
                NSColor(red: 0.08, green: 0.30, blue: 0.60, alpha: 1.0).setFill()
            } else if row == 2 && col >= 2 {
                // DEL / AC cyan accent
                NSColor(red: 0.10, green: 0.56, blue: 0.85, alpha: 1.0).setFill()
            } else {
                NSColor(red: 0.13, green: 0.44, blue: 0.78, alpha: 1.0).setFill()
            }
            kp.fill()
        }
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let sizes: [(Int, String)] = [
    (16, "icon_16x16.png"),
    (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"),
    (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"),
    (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"),
    (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"),
    (1024, "icon_512x512@2x.png")
]

for (sz, name) in sizes {
    let rep = renderIcon(size: sz)
    if let data = rep.representation(using: .png, properties: [:]) {
        try data.write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
    }
}
print("Generated iconset at \(outDir)")
