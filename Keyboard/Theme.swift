import UIKit

/// iPhone keyboard colours, light and dark.
enum Theme {
    static let bed = pair(0xE1E2E8, 0x2B2B2D)
    static let key = pair(0xFFFFFF, 0x6B6B6F)
    static let specialKey = pair(0xF4F4F7, 0x47474A)
    static let pressed = pair(0xC3C5CE, 0x98989E)
    static let ink = pair(0x000000, 0xFFFFFF)
    static let muted = pair(0x5F5F65, 0xC4C4CA)
    static let blue = pair(0x007AFF, 0x0A78F5)

    private static func pair(_ light: Int, _ dark: Int) -> UIColor {
        UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255,
                           alpha: 1)
        }
    }

    /// The iPhone's own font.
    static func font(_ size: CGFloat, bold: Bool = false) -> UIFont {
        .systemFont(ofSize: size, weight: bold ? .bold : .regular)
    }
}

/// Cuts one flag out of flags.png (72-pixel cells, 8 in a row, same order as `languages`).
enum Flags {
    private static let sheet: CGImage? = {
        guard let path = Bundle.main.path(forResource: "flags", ofType: "png") else { return nil }
        return UIImage(contentsOfFile: path)?.cgImage
    }()

    static func image(for code: String) -> UIImage? {
        guard let index = languages.firstIndex(where: { $0.code == code }) else { return nil }
        let cell = CGRect(x: (index % 8) * 72, y: (index / 8) * 72, width: 72, height: 72)
        guard let cut = sheet?.cropping(to: cell) else { return nil }
        return UIImage(cgImage: cut, scale: 3, orientation: .up)
    }
}
