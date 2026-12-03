import AppKit

@MainActor
final class BreezePicAppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        ImageLibrary.shared.openExternalURLs(urls)
    }

    func applicationShouldTerminateAfterLastWindowClosed(
        _ sender: NSApplication
    ) -> Bool {
        true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        ImageEditorModel.shared.confirmDiscardChanges() ? .terminateNow : .terminateCancel
    }
}
