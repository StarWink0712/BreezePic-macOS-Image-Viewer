import AppKit
import ImageIO
import SwiftUI

enum ImageThumbnail {
    static func load(_ url: URL, pixelLength: Int = 160) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: pixelLength,
            kCGImageSourceShouldCacheImmediately: true
        ] as CFDictionary)
    }
}

struct ThumbnailStrip: View {
    @ObservedObject var library: ImageLibrary

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                LazyHStack(spacing: 6) {
                    ForEach(Array(library.imageURLs.enumerated()), id: \.element) { index, url in
                        ThumbnailCell(url: url, isSelected: index == library.currentIndex) {
                            library.selectImage(at: index)
                        }
                        .id(url)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            }
            .scrollIndicators(.hidden)
            .onAppear { proxy.scrollTo(library.currentURL, anchor: .center) }
            .onChange(of: library.currentURL) { proxy.scrollTo(library.currentURL, anchor: .center) }
        }
        .frame(height: 86)
        .background(BreezePicAppearance.chrome)
        .overlay(alignment: .top) { BreezePicAppearance.border.frame(height: 1) }
    }
}

private struct ThumbnailCell: View {
    let url: URL
    let isSelected: Bool
    let action: () -> Void
    @State private var image: NSImage?

    @MainActor private static let cache: NSCache<NSURL, NSImage> = {
        let cache = NSCache<NSURL, NSImage>()
        cache.countLimit = 160
        cache.totalCostLimit = 24 * 1024 * 1024
        return cache
    }()

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                ZStack {
                    RoundedRectangle(cornerRadius: 4).fill(BreezePicAppearance.canvas)
                    if let image {
                        Image(nsImage: image).resizable().scaledToFit().padding(3)
                    } else {
                        Image(systemName: "photo").foregroundStyle(.secondary)
                    }
                }
                .frame(width: 80, height: 54)
                .overlay {
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(isSelected ? BreezePicAppearance.accent : .clear, lineWidth: 2)
                }
                Text(url.lastPathComponent)
                    .font(.system(size: 10))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(width: 80)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("打开 \(url.lastPathComponent)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .help(url.lastPathComponent)
        .task(id: url) {
            if let cached = Self.cache.object(forKey: url as NSURL) {
                image = cached
                return
            }
            let thumbnail = await Task.detached(priority: .utility) { ImageThumbnail.load(url) }.value
            guard !Task.isCancelled, let thumbnail else { return }
            let loaded = NSImage(cgImage: thumbnail, size: .zero)
            Self.cache.setObject(loaded, forKey: url as NSURL, cost: thumbnail.bytesPerRow * thumbnail.height)
            image = loaded
        }
    }
}
