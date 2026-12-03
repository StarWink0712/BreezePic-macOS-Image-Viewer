import AppKit
import ImageIO
import UniformTypeIdentifiers

@main
@MainActor
enum BreezePicBehaviorTests {
    static var checks = 0

    static func require(_ condition: @autoclosure () -> Bool, _ message: String) {
        precondition(condition(), message)
        checks += 1
    }

    static func near(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) < 0.000001 }

    static func main() throws {
        _ = NSApplication.shared
        let directory = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent("BreezePic-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try makeImage(at: directory.appendingPathComponent("01.png"), width: 1600, height: 1000)
        try makeImage(at: directory.appendingPathComponent("02.png"), width: 800, height: 1200)
        // Directory enumeration canonicalizes macOS's temporary-directory symlink.
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        let first = files.first { $0.lastPathComponent == "01.png" }!.standardizedFileURL
        let second = files.first { $0.lastPathComponent == "02.png" }!.standardizedFileURL
        try testNavigation(directory: directory, first: first, second: second)
        testCropGeometry()
        testCanvasGeometry()
        testCanvasInteractions()
        testWindowCloseGuard()
        testEditorCrop(first: first)
        let thumbnail = ImageThumbnail.load(first)
        require(thumbnail?.width == 160 && thumbnail?.height == 100, "Thumbnail should downsample without changing aspect ratio")
        require(ImageThumbnail.load(directory.appendingPathComponent("missing.png")) == nil, "Missing thumbnails must not produce a fake image")
        print("Passed \(checks) behavior checks.")
    }

    static func testNavigation(directory: URL, first: URL, second: URL) throws {
        let suite = "BreezePic-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = LastFolderStore(defaults: defaults)
        let decision = NavigationDecision()
        let library = ImageLibrary(lastFolderStore: store) { decision.confirm() }
        require(library.openExternalURLs([directory]), "Folder should open")
        require(library.imageURLs == [first, second], "Folder list should retain filename order")
        let editor = ImageEditorModel()
        editor.load(first)
        editor.brightness = 0.2
        decision.allowed = false
        library.showNext()
        require(library.currentURL == first && library.currentIndex == 0, "Cancelled next must retain current image and index")
        require(editor.hasUnexportedChanges && editor.brightness == 0.2, "Cancelled navigation must retain edits")
        library.selectImage(at: 1)
        require(library.currentURL == first, "Cancelled thumbnail selection must retain current image")
        require(!library.openExternalURLs([second]), "Cancelled external open must report failure")
        require(!library.openDroppedURLs([second]), "Cancelled drop must report failure")
        require(!library.openImportedPhoto(second), "Cancelled Photos import must report failure")
        require(!library.openExternalURLs([directory]), "Cancelled folder open must report failure")
        let rememberedFolder = try store.resolve()?.url
        require(rememberedFolder?.standardizedFileURL == directory.standardizedFileURL, "Cancelled folder open must not change the bookmark")
        let before = decision.prompts
        require(library.openExternalURLs([first]), "Reopening the same image should be a no-op")
        library.selectImage(at: 0)
        library.selectImage(at: 99)
        require(decision.prompts == before, "Same-image and invalid selections must not prompt")
        decision.allowed = true
        library.showNext()
        require(library.currentURL == second && library.currentIndex == 1, "Accepted next must navigate")
        library.showPrevious()
        require(library.currentURL == first && library.currentIndex == 0, "Previous should navigate through the same guard")
    }

    static func testCropGeometry() {
        let size = CGSize(width: 1600, height: 1000)
        let initial = CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8)
        require(CropAspectRatio.free.normalizedRatio(imageSize: size) == nil, "Free crop must not impose an aspect")
        for option in CropAspectRatio.allCases where option != .free {
            let aspect = option.normalizedRatio(imageSize: size)!
            let rect = CropGeometry.fitted(initial, aspect: aspect)
            require(near(rect.width / rect.height, aspect), "Preset must account for image pixel aspect")
            for handle in CropHandle.allCases {
                for point in [CGPoint(x: -0.3, y: -0.2), CGPoint(x: 1.3, y: 1.2), CGPoint(x: 0.5, y: 0.5)] {
                    let resized = CropGeometry.resized(rect, handle: handle, to: point, aspect: aspect)
                    require(resized.minX >= -0.000001 && resized.minY >= -0.000001 && resized.maxX <= 1.000001 && resized.maxY <= 1.000001, "Resized crop must stay within the image")
                    require(near(resized.width / resized.height, aspect), "Every handle must preserve the fixed ratio")
                    require(resized.width > 0 && resized.height > 0, "Dragging across a handle must not invert the selection")
                }
            }
        }
        let moved = CropGeometry.moved(initial, by: CGSize(width: 2, height: -2))
        require(near(moved.maxX, 1) && near(moved.minY, 0), "Moving must clamp to image edges")
        require(moved.size == initial.size, "Moving must preserve crop size")
        let drawn = CropGeometry.drawn(from: CGPoint(x: 0.8, y: 0.8), to: CGPoint(x: 0.1, y: 0.2), aspect: 1)
        require(near(drawn.width, drawn.height) && near(drawn.maxX, 0.8) && near(drawn.maxY, 0.8), "Reverse-direction drawing must preserve ratio and anchor")
        let free = CropGeometry.resized(initial, handle: .left, to: CGPoint(x: 0.3, y: 0.5), aspect: nil)
        require(near(free.minX, 0.3) && near(free.maxX, initial.maxX) && free.height == initial.height, "Free edge resizing must keep opposite edge fixed")
    }

    static func testCanvasGeometry() {
        let viewport = CGSize(width: 600, height: 400)
        let size = CGSize(width: 1600, height: 1000)
        let old = CanvasGeometry.imageFrame(size: size, scale: 0.3, viewport: viewport)
        let next = CanvasGeometry.imageFrame(size: size, scale: 1, viewport: viewport)
        let anchor = CGPoint(x: 400, y: 240)
        let origin = CanvasGeometry.scrollOrigin(oldFrame: old, newFrame: next, oldOrigin: .zero, anchor: anchor, documentSize: CGSize(width: 1638, height: 1038), viewport: viewport)
        require(near((anchor.x - old.minX) / old.width, (origin.x + anchor.x - next.minX) / next.width), "Zoom must retain the image point under the pointer horizontally")
        require(near((anchor.y - old.minY) / old.height, (origin.y + anchor.y - next.minY) / next.height), "Zoom must retain the image point under the pointer vertically")
        let small = CanvasGeometry.imageFrame(size: size, scale: 0.1, viewport: viewport)
        let reset = CanvasGeometry.scrollOrigin(oldFrame: next, newFrame: small, oldOrigin: origin, anchor: anchor, documentSize: viewport, viewport: viewport)
        require(reset == .zero, "A fitted image must not retain an out-of-bounds scroll origin")
        require(near(small.midX, viewport.width / 2) && near(small.midY, viewport.height / 2), "Small images must remain centered")
    }

    static func testWindowCloseGuard() {
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 800, height: 520), styleMask: [.titled, .closable], backing: .buffered, defer: true)
        let original = CloseDelegate()
        window.delegate = original
        var allowed = false
        let guardDelegate = WindowCloseGuard.Coordinator { allowed }
        guardDelegate.attach(to: window)
        require(!guardDelegate.windowShouldClose(window), "Cancel must veto window close")
        require(original.closeCalls == 0, "Veto must not call the original delegate")
        allowed = true
        require(guardDelegate.windowShouldClose(window), "Accepted close must reach the original delegate")
        require(original.closeCalls == 1, "Original delegate must be called once")
        require(guardDelegate.responds(to: #selector(NSWindowDelegate.windowDidResize(_:))), "Proxy must preserve original delegate capabilities")
        window.delegate?.windowDidResize?(Notification(name: NSWindow.didResizeNotification, object: window))
        require(original.resizeCalls == 1, "Proxy must forward resize callbacks")
        guardDelegate.detach()
        require(window.delegate === original, "Detaching must restore the original delegate")
    }

    static func testCanvasInteractions() {
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 600, height: 400), styleMask: [.titled], backing: .buffered, defer: true)
        let scroll = CanvasScrollView(frame: CGRect(x: 0, y: 0, width: 600, height: 400))
        window.contentView = scroll
        scroll.documentView = scroll.picture
        scroll.naturalSize = CGSize(width: 1600, height: 1000)
        scroll.configure(fit: false, zoom: 1)
        scroll.contentView.scroll(to: CGPoint(x: 300, y: 200))

        // Send events directly to an unshown view; no system input is synthesized.
        func mouse(_ type: NSEvent.EventType, at point: CGPoint, clicks: Int = 1) -> NSEvent {
            let location = scroll.contentView.convert(
                CGPoint(x: scroll.contentView.bounds.minX + point.x, y: scroll.contentView.bounds.minY + point.y), to: nil
            )
            return NSEvent.mouseEvent(with: type, location: location, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: clicks, pressure: 1)!
        }

        scroll.picture.isSpacePressed = true
        scroll.picture.mouseDown(with: mouse(.leftMouseDown, at: CGPoint(x: 200, y: 160)))
        scroll.picture.mouseDragged(with: mouse(.leftMouseDragged, at: CGPoint(x: 280, y: 220)))
        require(near(scroll.contentView.bounds.minX, 220) && near(scroll.contentView.bounds.minY, 140), "Space-drag must move the image with the pointer on both axes")
        scroll.picture.mouseUp(with: mouse(.leftMouseUp, at: CGPoint(x: 280, y: 220)))
        scroll.picture.isSpacePressed = false

        scroll.picture.mouseDown(with: mouse(.leftMouseDown, at: CGPoint(x: 300, y: 200), clicks: 2))
        require(scroll.picture.imageFrame.width <= 600 && scroll.picture.imageFrame.height <= 400, "Double-clicking actual size must fit the image")
        scroll.picture.mouseDown(with: mouse(.leftMouseDown, at: CGPoint(x: 300, y: 200), clicks: 2))
        require(near(scroll.picture.imageFrame.width, 1600), "Double-clicking a fitted image must restore actual size")
        let anchor = CGPoint(x: 300, y: 200)
        scroll.zoom(at: mouse(.mouseMoved, at: anchor), factor: 100)
        require(near(scroll.picture.imageFrame.width, 1600 * 8), "Gesture zoom must respect the maximum scale")
        scroll.cropMode = true
        scroll.zoom(at: mouse(.mouseMoved, at: anchor), factor: 0.5)
        require(near(scroll.picture.imageFrame.width, 1600 * 8), "Crop mode must block canvas zoom")
        scroll.removeKeyboardMonitor()
    }

    static func testEditorCrop(first: URL) {
        let editor = ImageEditorModel()
        require(editor.confirmDiscardChanges(), "Clean editor must leave without a prompt")
        editor.load(first)
        let ratio = CropAspectRatio.square.normalizedRatio(imageSize: editor.outputPixelSize)
        editor.applyCrop(normalizedRect: CropGeometry.fitted(CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8), aspect: ratio))
        require(editor.outputPixelSize == CGSize(width: 800, height: 800), "Square crop must round to exact square pixels")
        require(editor.hasUnexportedChanges, "Applied crop must be protected until exported")
        editor.undo()
        require(editor.outputPixelSize == CGSize(width: 1600, height: 1000) && !editor.isDirty, "Undo crop must restore original pixels and edit state")
        editor.redo()
        require(editor.outputPixelSize == CGSize(width: 800, height: 800), "Redo must restore the crop")
        editor.resetAll()
        require(!editor.hasUnexportedChanges, "Reset must clear the unsaved state")
    }

    static func makeImage(at url: URL, width: Int, height: Int) throws {
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(NSColor.orange.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, context.makeImage()!, nil)
        precondition(CGImageDestinationFinalize(destination))
    }
}

@MainActor
private final class CloseDelegate: NSObject, NSWindowDelegate {
    var closeCalls = 0
    var resizeCalls = 0
    func windowShouldClose(_ sender: NSWindow) -> Bool { closeCalls += 1; return true }
    func windowDidResize(_ notification: Notification) { resizeCalls += 1 }
}

@MainActor
private final class NavigationDecision {
    var allowed = true
    var prompts = 0
    func confirm() -> Bool { prompts += 1; return allowed }
}
