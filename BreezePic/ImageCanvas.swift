import AppKit
import SwiftUI

enum CanvasGeometry {
    static func imageFrame(size: CGSize, scale: CGFloat, viewport: CGSize) -> CGRect {
        let displayed = CGSize(width: size.width * scale, height: size.height * scale)
        return CGRect(
            x: max(19, (viewport.width - displayed.width) / 2),
            y: max(19, (viewport.height - displayed.height) / 2),
            width: displayed.width, height: displayed.height
        )
    }

    static func scrollOrigin(
        oldFrame: CGRect, newFrame: CGRect, oldOrigin: CGPoint,
        anchor: CGPoint, documentSize: CGSize, viewport: CGSize
    ) -> CGPoint {
        let x = (oldOrigin.x + anchor.x - oldFrame.minX) / oldFrame.width
        let y = (oldOrigin.y + anchor.y - oldFrame.minY) / oldFrame.height
        return CGPoint(
            x: min(max(newFrame.minX + x * newFrame.width - anchor.x, 0), max(documentSize.width - viewport.width, 0)),
            y: min(max(newFrame.minY + y * newFrame.height - anchor.y, 0), max(documentSize.height - viewport.height, 0))
        )
    }
}

struct ImageCanvas: NSViewRepresentable {
    let image: NSImage
    let pixelSize: CGSize
    @Binding var fitToWindow: Bool
    @Binding var zoom: CGFloat
    let cropMode: Bool
    @Binding var cropSelection: CGRect
    let cropAspectRatio: CGFloat?

    func makeNSView(context: Context) -> CanvasScrollView {
        let scroll = CanvasScrollView()
        scroll.hasHorizontalScroller = true
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.drawsBackground = true
        scroll.documentView = scroll.picture
        scroll.installKeyboardMonitor()
        return scroll
    }

    func updateNSView(_ scroll: CanvasScrollView, context: Context) {
        scroll.backgroundColor = NSColor(BreezePicAppearance.canvas)
        scroll.picture.image = image
        scroll.naturalSize = pixelSize
        scroll.cropMode = cropMode
        scroll.onZoom = { fit, value in
            fitToWindow = fit
            zoom = value
        }
        if cropMode {
            let overlay = CropSelectionOverlay(selection: $cropSelection, aspectRatio: cropAspectRatio)
            if let host = scroll.picture.cropOverlay {
                host.rootView = overlay
            } else {
                let host = NSHostingView(rootView: overlay)
                scroll.picture.cropOverlay = host
                scroll.picture.addSubview(host)
            }
        } else {
            scroll.picture.cropOverlay?.removeFromSuperview()
            scroll.picture.cropOverlay = nil
        }
        scroll.configure(fit: fitToWindow, zoom: zoom)
    }

    static func dismantleNSView(_ scroll: CanvasScrollView, coordinator: ()) {
        scroll.removeKeyboardMonitor()
    }
}

final class CanvasScrollView: NSScrollView {
    let picture = CanvasPictureView()
    var naturalSize = CGSize(width: 1, height: 1)
    var cropMode = false {
        didSet { if cropMode { picture.isSpacePressed = false } }
    }
    var onZoom: ((Bool, CGFloat) -> Void)?
    private var isFitting = true
    private var scale: CGFloat = 1
    private var keyboardMonitor: Any?
    private var layingOut = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        picture.viewport = self
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        NotificationCenter.default.removeObserver(self, name: NSWindow.didResignKeyNotification, object: nil)
        if let window {
            NotificationCenter.default.addObserver(self, selector: #selector(resetSpaceKey), name: NSWindow.didResignKeyNotification, object: window)
        }
    }

    @objc private func resetSpaceKey() {
        picture.isSpacePressed = false
        NSCursor.arrow.set()
    }

    func configure(fit: Bool, zoom: CGFloat) {
        let changed = isFitting != fit || (!fit && scale != zoom)
        isFitting = fit
        let viewport = contentView.bounds.size
        let nextScale = fit ? fitScale(viewport) : zoom
        if changed || picture.imageFrame.size != CGSize(width: naturalSize.width * nextScale, height: naturalSize.height * nextScale) {
            resizeImage(scale: nextScale, anchor: CGPoint(x: viewport.width / 2, y: viewport.height / 2))
        }
        picture.needsDisplay = true
        picture.cropOverlay?.frame = picture.imageFrame
    }

    override func layout() {
        super.layout()
        guard !layingOut else { return }
        let viewport = contentView.bounds.size
        resizeImage(scale: isFitting ? fitScale(viewport) : scale, anchor: CGPoint(x: viewport.width / 2, y: viewport.height / 2))
    }

    private func fitScale(_ viewport: CGSize) -> CGFloat {
        max(min(max(viewport.width - 38, 1) / naturalSize.width, max(viewport.height - 38, 1) / naturalSize.height), 0.01)
    }

    private func resizeImage(scale nextScale: CGFloat, anchor: CGPoint) {
        layingOut = true
        defer { layingOut = false }
        let viewport = contentView.bounds.size
        let oldFrame = picture.imageFrame
        let oldOrigin = contentView.bounds.origin
        let frame = CanvasGeometry.imageFrame(size: naturalSize, scale: nextScale, viewport: viewport)
        let documentSize = CGSize(width: max(viewport.width, frame.width + 38), height: max(viewport.height, frame.height + 38))
        picture.setFrameSize(documentSize)
        picture.imageFrame = frame
        picture.cropOverlay?.frame = frame
        scale = nextScale
        if oldFrame.width > 0, oldFrame.height > 0 {
            contentView.scroll(to: CanvasGeometry.scrollOrigin(oldFrame: oldFrame, newFrame: frame, oldOrigin: oldOrigin, anchor: anchor, documentSize: documentSize, viewport: viewport))
        }
        reflectScrolledClipView(contentView)
        picture.needsDisplay = true
    }

    func zoom(at event: NSEvent, factor: CGFloat) {
        guard !cropMode else { return }
        let point = contentView.convert(event.locationInWindow, from: nil)
        let anchor = CGPoint(x: point.x - contentView.bounds.minX, y: point.y - contentView.bounds.minY)
        isFitting = false
        resizeImage(scale: min(max(scale * factor, 0.1), 8), anchor: anchor)
        onZoom?(false, scale)
    }

    func toggleActualSize(at event: NSEvent) {
        guard !cropMode else { return }
        if isFitting {
            zoom(at: event, factor: 1 / scale)
        } else {
            isFitting = true
            let viewport = contentView.bounds.size
            resizeImage(scale: fitScale(viewport), anchor: CGPoint(x: viewport.width / 2, y: viewport.height / 2))
            onZoom?(true, 1)
        }
    }

    override func magnify(with event: NSEvent) { zoom(at: event, factor: 1 + event.magnification) }

    override func scrollWheel(with event: NSEvent) {
        if event.modifierFlags.contains(.command) || event.modifierFlags.contains(.option) {
            zoom(at: event, factor: pow(1.01, event.scrollingDeltaY))
        } else if !cropMode {
            super.scrollWheel(with: event)
        }
    }

    func installKeyboardMonitor() {
        keyboardMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            guard let self, event.window === self.window, event.keyCode == 49 else { return event }
            if event.type == .keyUp {
                let wasPressed = self.picture.isSpacePressed
                self.resetSpaceKey()
                return wasPressed ? nil : event
            }
            guard !self.cropMode, event.modifierFlags.intersection([.command, .option, .control]).isEmpty,
                  !(self.window?.firstResponder is NSTextView), !(self.window?.firstResponder is NSControl),
                  let location = self.window?.mouseLocationOutsideOfEventStream,
                  self.bounds.contains(self.convert(location, from: nil)) else { return event }
            self.picture.isSpacePressed = true
            NSCursor.openHand.set()
            return nil
        }
    }

    func removeKeyboardMonitor() {
        if let keyboardMonitor { NSEvent.removeMonitor(keyboardMonitor) }
        keyboardMonitor = nil
        NotificationCenter.default.removeObserver(self, name: NSWindow.didResignKeyNotification, object: nil)
    }
}

final class CanvasPictureView: NSView {
    var image: NSImage?
    var imageFrame = CGRect.zero
    var cropOverlay: NSHostingView<CropSelectionOverlay>?
    weak var viewport: CanvasScrollView?
    var isSpacePressed = false
    private var dragOrigin: CGPoint?
    private var dragStart: CGPoint?

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard let image else { return }
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = .black.withAlphaComponent(0.12)
        shadow.shadowBlurRadius = 6
        shadow.shadowOffset = CGSize(width: 0, height: -3)
        shadow.set()
        NSColor(BreezePicAppearance.paper).setFill()
        imageFrame.insetBy(dx: -3, dy: -3).fill()
        NSGraphicsContext.restoreGraphicsState()
        image.draw(in: imageFrame, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high])
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        if event.clickCount == 2 {
            viewport?.toggleActualSize(at: event)
        } else if isSpacePressed, let viewport, !viewport.cropMode {
            dragOrigin = viewport.contentView.bounds.origin
            let point = viewport.contentView.convert(event.locationInWindow, from: nil)
            dragStart = CGPoint(x: point.x - viewport.contentView.bounds.minX, y: point.y - viewport.contentView.bounds.minY)
            NSCursor.closedHand.set()
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let viewport, let dragOrigin, let dragStart, !viewport.cropMode else { return }
        let converted = viewport.contentView.convert(event.locationInWindow, from: nil)
        let point = CGPoint(x: converted.x - viewport.contentView.bounds.minX, y: converted.y - viewport.contentView.bounds.minY)
        let size = viewport.contentView.bounds.size
        let origin = CGPoint(
            x: min(max(dragOrigin.x - (point.x - dragStart.x), 0), max(bounds.width - size.width, 0)),
            y: min(max(dragOrigin.y - (point.y - dragStart.y), 0), max(bounds.height - size.height, 0))
        )
        viewport.contentView.scroll(to: origin)
        viewport.reflectScrolledClipView(viewport.contentView)
    }

    override func mouseUp(with event: NSEvent) {
        dragOrigin = nil
        dragStart = nil
        (isSpacePressed ? NSCursor.openHand : NSCursor.arrow).set()
    }
}
