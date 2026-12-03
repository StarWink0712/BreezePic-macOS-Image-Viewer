import AppKit
import SwiftUI

@MainActor
enum BreezePicAppearance {
    static let accent = adaptive(light: 0x98613E, dark: 0xD6A47D)
    static let chrome = adaptive(light: 0xF3F0EB, dark: 0x302C28)
    static let panel = adaptive(light: 0xF8F5F0, dark: 0x342E29)
    static let canvas = adaptive(light: 0xE7E1D6, dark: 0x211E1A)
    static let border = adaptive(light: 0xD7D0C5, dark: 0x4A4037)
    static let hover = adaptive(light: 0xE5DDD0, dark: 0x4D4136)
    static let selection = adaptive(light: 0xE7D8C5, dark: 0x4B382B)
    static let paper = Color(red: 0.984, green: 0.980, blue: 0.961)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let value = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                ? dark : light
            return NSColor(
                srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
                green: CGFloat((value >> 8) & 0xFF) / 255,
                blue: CGFloat(value & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

struct CompactIconButton: View {
    let title: String
    let systemImage: String
    var isSelected = false
    var size: CGFloat = 28
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13))
                .foregroundStyle(isSelected ? BreezePicAppearance.accent : .primary)
                .frame(width: size, height: size)
                .background(background, in: RoundedRectangle(cornerRadius: 5))
                .contentShape(Rectangle())
                .opacity(isEnabled ? 1 : 0.35)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(title)
        .help(title)
    }

    private var background: Color {
        if isSelected {
            return BreezePicAppearance.selection
        }
        return isHovered && isEnabled ? BreezePicAppearance.hover : .clear
    }
}
