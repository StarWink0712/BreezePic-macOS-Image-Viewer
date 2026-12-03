import SwiftUI

@main
struct BreezePicApp: App {
    @NSApplicationDelegateAdaptor(BreezePicAppDelegate.self) private var appDelegate
    @StateObject private var library = ImageLibrary.shared
    @StateObject private var editor = ImageEditorModel.shared
    @StateObject private var photos = PhotosLibraryModel.shared
    @StateObject private var wallpaper = WallpaperManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .environmentObject(editor)
                .environmentObject(photos)
                .environmentObject(wallpaper)
                .tint(BreezePicAppearance.accent)
                .frame(minWidth: 800, minHeight: 520)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unifiedCompact)
        .defaultSize(width: 1000, height: 680)
        .commands {
            ViewerCommands(library: library, editor: editor)
        }
    }
}

private struct ViewerCommands: Commands {
    @ObservedObject var library: ImageLibrary
    @ObservedObject var editor: ImageEditorModel
    @AppStorage("BreezePic.showThumbnails") private var showThumbnails = false
    @FocusedValue(\.breezePicCropMode) private var cropMode

    private var isCropping: Bool { cropMode == true }

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("打开图片…") {
                library.chooseImage()
            }
            .keyboardShortcut("o", modifiers: .command)
            .disabled(isCropping)

            Button("打开文件夹…") {
                library.chooseFolder()
            }
            .keyboardShortcut("o", modifiers: [.command, .shift])
            .disabled(isCropping)
        }

        CommandGroup(replacing: .saveItem) {
            Button("另存为…") {
                editor.chooseExportDestination()
            }
            .keyboardShortcut("s", modifiers: [.command, .shift])
            .disabled(!editor.canExport || isCropping)
        }

        CommandGroup(replacing: .undoRedo) {
            Button("撤销") {
                editor.undo()
            }
            .keyboardShortcut("z", modifiers: .command)
            .disabled(!editor.canUndo || isCropping)

            Button("重做") {
                editor.redo()
            }
            .keyboardShortcut("z", modifiers: [.command, .shift])
            .disabled(!editor.canRedo || isCropping)
        }

        CommandMenu("浏览") {
            Toggle("显示缩略图", isOn: $showThumbnails)
                .keyboardShortcut("t", modifiers: [.command, .shift])
            Divider()

            Button("上一张") {
                library.showPrevious()
            }
            .keyboardShortcut(.leftArrow, modifiers: [])
            .disabled(!library.canShowPrevious || isCropping)

            Button("下一张") {
                library.showNext()
            }
            .keyboardShortcut(.rightArrow, modifiers: [])
            .disabled(!library.canShowNext || isCropping)

            Divider()

            Button("在 Finder 中显示") {
                library.revealCurrentImage()
            }
            .disabled(library.currentURL == nil)
        }

        CommandMenu("图像") {
            Button("向左旋转") {
                editor.rotateCounterclockwise()
            }
            .disabled(!editor.canEdit || isCropping)

            Button("向右旋转") {
                editor.rotateClockwise()
            }
            .disabled(!editor.canEdit || isCropping)

            Divider()

            Button("水平翻转") {
                editor.flipHorizontal()
            }
            .disabled(!editor.canEdit || isCropping)

            Button("垂直翻转") {
                editor.flipVertical()
            }
            .disabled(!editor.canEdit || isCropping)

            Divider()

            Button("恢复原图") {
                editor.resetAll()
            }
            .disabled(!editor.isDirty || isCropping)
        }
    }
}
