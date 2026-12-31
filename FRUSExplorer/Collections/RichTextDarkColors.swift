// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - DarkPageInk

/// How a dark color is made light enough to read on a dark page: in its own hue, and by no more than it takes (row L217, the owner's answer
/// 1128).
///
/// Hue, strength and lightness are those of OKLCH, in which a color made lighter still looks the same hue. In RGB, a blue made lighter turns
/// violet. A strength that no screen has at the new lightness gives way.
///
/// **One ground for every note.** A note stands on several dark grounds: an iPhone's Research, in a sheet, is the lightest (#2C2C2E), and a Mac's
/// collection one of the darkest (#1E1E1E). A color that can be read on the lightest can be read on all of them, 5.4 to 1 on the Mac's, and
/// a word is then one color wherever it's read. On an iPhone 59 of its picker's 120 colors were under 4.5 to 1 there, and 31 under 2.
///
/// Version history:
///   1.0 — 2026-12-31: row L217
enum DarkPageInk {
    /// A color by its sRGB parts, each from 0 to 1.
    typealias RGB = SIMD3<Double>

    /// The least contrast of a word with its page: the app's own, for small words.
    static let floor = 4.5
    /// The lightest ground that a note has in the dark.
    static let ground = RGB(44, 44, 46) / 255
    /// The same with Increase Contrast on, which makes the grounds lighter.
    static let groundOfIncreasedContrast = RGB(54, 54, 56) / 255

    /// `color` made lighter until words in it can be read on `ground`, or `nil` where they can as it is.
    static func lightened(_ color: RGB, on ground: RGB) -> RGB? {
        guard contrast(color, ground) < floor else { return nil }
        let (lightness, strength, hue) = oklch(color)
        // White is always enough, so `enough` is, all the way down.
        var short = lightness, enough = 1.0
        for _ in 0..<24 {
            let middle = (short + enough) / 2
            if contrast(shown(middle, strength, hue), ground) < floor { short = middle } else { enough = middle }
        }
        return shown(enough, strength, hue)
    }

    /// The contrast of two colors, as WCAG counts it.
    static func contrast(_ one: RGB, _ other: RGB) -> Double {
        let a = luminance(one) + 0.05, b = luminance(other) + 0.05
        return max(a, b) / min(a, b)
    }

    /// A color's relative luminance.
    private static func luminance(_ color: RGB) -> Double {
        0.2126 * linear(color.x) + 0.7152 * linear(color.y) + 0.0722 * linear(color.z)
    }

    /// An sRGB part as light, and light as an sRGB part.
    private static func linear(_ part: Double) -> Double { part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4) }
    private static func encoded(_ light: Double) -> Double { light <= 0.0031308 ? light * 12.92 : 1.055 * pow(light, 1 / 2.4) - 0.055 }

    /// A color's lightness, strength and hue.
    private static func oklch(_ color: RGB) -> (lightness: Double, strength: Double, hue: Double) {
        let r = linear(color.x), g = linear(color.y), b = linear(color.z)
        let l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b), m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
        let s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
        let green = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s, yellow = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
        return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, hypot(green, yellow), atan2(yellow, green))
    }

    /// The color of a lightness and a hue, as strong as `strength` or as a screen can show it.
    private static func shown(_ lightness: Double, _ strength: Double, _ hue: Double) -> RGB {
        if let color = rgb(lightness, strength, hue) { return color }
        var weak = 0.0, strong = strength
        for _ in 0..<20 {
            let middle = (weak + strong) / 2
            if rgb(lightness, middle, hue) == nil { strong = middle } else { weak = middle }
        }
        return rgb(lightness, weak, hue) ?? RGB(1, 1, 1)
    }

    /// The color as a screen draws it, in 256 steps a part, or `nil` where no screen has it.
    private static func rgb(_ lightness: Double, _ strength: Double, _ hue: Double) -> RGB? {
        let a = strength * cos(hue), b = strength * sin(hue)
        let l = pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3), m = pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3)
        let s = pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3)
        let light = [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
                     -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s]
        guard light.allSatisfy({ (-0.0001...1.0001).contains($0) }) else { return nil }
        let parts = light.map { (encoded(min(max($0, 0), 1)) * 255).rounded() / 255 }
        return RGB(parts[0], parts[1], parts[2])
    }
}

// MARK: - RichTextDarkColors

/// Draws the words of a note that the reader gave a dark color lighter in the dark appearance, so that they can be read (row L217, the owner's
/// answer 1128). In the light one they are as chosen, and so is a light color in either.
///
/// **The text itself isn't touched.** TextKit asks its content storage's delegate how each paragraph that it lays out is to be drawn, and this
/// gives it one whose dark words are in another color. What's kept, copied, exported and typed beside them, and what the color pickers show, is
/// the color the reader chose, because that is still the one in the text. (``RichTextOwnColor`` does write the color it shows into the text,
/// and marks the words so that it can take it out again. It was made for words with no color, which are typed into, and is left as it is.)
///
/// The color it gives follows the appearance by itself, so turning the dark on or off needs nothing more.
///
/// Tried on 2026-12-31 in an `NSTextView` that was never shown: navy was drawn lighter on a dark window and navy on a light one, a letter typed
/// into it was kept in navy, and neither NSTextView nor UIKit (26.5) sets a delegate of its own there.
///
/// Version history:
///   1.0 — 2026-12-31: row L217
final class RichTextDarkColors: NSObject, NSTextContentStorageDelegate {
    #if os(macOS)
    /// The platform's own color.
    typealias PageColor = NSColor
    #else
    /// The platform's own color.
    typealias PageColor = UIColor
    #endif

    func textContentStorage(_ textContentStorage: NSTextContentStorage, textParagraphWith range: NSRange) -> NSTextParagraph? {
        guard let text = textContentStorage.textStorage?.attributedSubstring(from: range) else { return nil }
        // With none given, TextKit makes the paragraph as it would have.
        return Self.drawn(text).map { NSTextParagraph(attributedString: $0) }
    }

    /// `text` as it is drawn, or `nil` where that is how it is kept.
    static func drawn(_ text: NSAttributedString) -> NSAttributedString? {
        var words: [(range: NSRange, color: PageColor)] = []
        text.enumerateAttribute(.foregroundColor, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            if let color = (value as? PageColor).flatMap(readable) { words.append((range, color)) }
        }
        guard !words.isEmpty else { return nil }
        let copy = NSMutableAttributedString(attributedString: text)
        for (range, color) in words { copy.addAttribute(.foregroundColor, value: color, range: range) }
        return copy
    }

    /// A color that is `color` in the light appearance and can be read in the dark one, or `nil` for one that can be read there as it is, or
    /// that has a dark form of its own, as the system's have.
    static func readable(_ color: PageColor) -> PageColor? {
        guard let chosen = parts(of: color) else { return nil }
        let lighter = DarkPageInk.lightened(chosen, on: DarkPageInk.ground).map(page)
        let withContrast = DarkPageInk.lightened(chosen, on: DarkPageInk.groundOfIncreasedContrast).map(page)
        guard lighter != nil || withContrast != nil else { return nil }
        #if os(macOS)
        return NSColor(name: nil) { appearance in
            switch appearance.bestMatch(from: [.aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua]) {
            case .darkAqua: lighter ?? color
            case .accessibilityHighContrastDarkAqua: withContrast ?? color
            default: color
            }
        }
        #else
        return UIColor { traits in
            guard traits.userInterfaceStyle == .dark else { return color }
            return (traits.accessibilityContrast == .high ? withContrast : lighter) ?? color
        }
        #endif
    }

    /// A color by its parts, or `nil` for one that has a dark form of its own.
    private static func parts(of color: PageColor) -> DarkPageInk.RGB? {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        #if os(macOS)
        guard color.type == .componentBased, let fixed = color.usingColorSpace(.sRGB) else { return nil }
        fixed.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        #else
        let light = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        guard light == color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)),
              light.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return nil }
        #endif
        // A color of a wider space than sRGB has parts outside it.
        return DarkPageInk.RGB(Double(red), Double(green), Double(blue)).clamped(lowerBound: .zero, upperBound: .one)
    }

    /// A color of the platform's by its parts.
    private static func page(_ color: DarkPageInk.RGB) -> PageColor {
        #if os(macOS)
        NSColor(srgbRed: color.x, green: color.y, blue: color.z, alpha: 1)
        #else
        UIColor(red: color.x, green: color.y, blue: color.z, alpha: 1)
        #endif
    }
}
