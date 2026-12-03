import AppKit
import SwiftUI

struct WindowCloseGuard: NSViewRepresentable {
    let confirmClose: () -> Bool

    func makeCoordinator() -> Coordinator { Coordinator(confirmClose: confirmClose) }

    func makeNSView(context: Context) -> ObserverView {
        let view = ObserverView()
        view.attach = { context.coordinator.attach(to: $0) }
        return view
    }

    func updateNSView(_ view: ObserverView, context: Context) {
        context.coordinator.confirmClose = confirmClose
        context.coordinator.attach(to: view.window)
    }

    static func dismantleNSView(_ view: ObserverView, coordinator: Coordinator) {
        coordinator.detach()
    }

    final class ObserverView: NSView {
        var attach: ((NSWindow?) -> Void)?
        override func viewDidMoveToWindow() { attach?(window) }
    }

    @MainActor
    final class Coordinator: NSObject, NSWindowDelegate {
        var confirmClose: () -> Bool
        private weak var window: NSWindow?
        // Objective-C introspection is nonisolated; window operations stay on the main actor.
        nonisolated(unsafe) private weak var originalDelegate: NSWindowDelegate?

        init(confirmClose: @escaping () -> Bool) { self.confirmClose = confirmClose }

        func attach(to window: NSWindow?) {
            guard let window, window.delegate !== self else { return }
            detach()
            self.window = window
            originalDelegate = window.delegate
            window.delegate = self
        }

        func detach() {
            if window?.delegate === self { window?.delegate = originalDelegate }
            window = nil
            originalDelegate = nil
        }

        func windowShouldClose(_ sender: NSWindow) -> Bool {
            guard confirmClose() else { return false }
            return originalDelegate?.windowShouldClose?(sender) ?? true
        }

        nonisolated override func responds(to selector: Selector!) -> Bool {
            super.responds(to: selector) || (originalDelegate?.responds(to: selector) ?? false)
        }

        nonisolated override func forwardingTarget(for selector: Selector!) -> Any? {
            originalDelegate?.responds(to: selector) == true ? originalDelegate : super.forwardingTarget(for: selector)
        }
    }
}
