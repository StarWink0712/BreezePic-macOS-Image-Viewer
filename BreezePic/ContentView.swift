import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var library: ImageLibrary
    @EnvironmentObject private var editor: ImageEditorModel
    @EnvironmentObject private var photos: PhotosLibraryModel
    @EnvironmentObject private var wallpaper: WallpaperManager
    @State private var fitToWindow = true
    @State private var zoom: CGFloat = 1
    @State private var isDropTargeted = false
    @State private var showInspector = true
    @State private var cropMode = false
    @State private var showPhotosLibrary = false
    @State private var showWallpaperSheet = false
    @AppStorage("BreezePic.showThumbnails") private var showThumbnails = false
    @State private var cropAspect = CropAspectRatio.free
    @State private var cropSelection = CGRect(
        x: 0.1,
        y: 0.1,
        width: 0.8,
        height: 0.8
    )

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    viewer
                    if showThumbnails, !library.imageURLs.isEmpty {
                        ThumbnailStrip(library: library)
                            .disabled(cropMode)
                    }
                }

                if showInspector {
                    Rectangle()
                        .fill(BreezePicAppearance.border)
                        .frame(width: 1)
                    EditInspector(editor: editor, beginCrop: beginCrop)
                        .disabled(cropMode)
                }
            }
            statusBar
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                HStack(spacing: 8) {
                    HStack(spacing: 2) {
                        Menu {
                            Button("打开图片…") { library.chooseImage() }
                            Button("打开文件夹…") { library.chooseFolder() }
                        } label: {
                            Image(systemName: "folder")
                                .font(.system(size: 13))
                                .frame(width: 28, height: 28)
                        }
                        .menuStyle(.borderlessButton)
                        .menuIndicator(.hidden)
                        .fixedSize()
                        .accessibilityLabel("打开图片或文件夹")
                        .help("打开图片或文件夹")

                        CompactIconButton(title: "系统照片", systemImage: "photo.stack") {
                            showPhotosLibrary = true
                        }
                    }
                    .disabled(cropMode)
                    Divider().frame(height: 16)
                    HStack(spacing: 2) {
                        CompactIconButton(title: "上一张（←）", systemImage: "chevron.left") {
                            library.showPrevious()
                        }
                        .disabled(!library.canShowPrevious || cropMode)
                        Text(library.positionText)
                            .font(.system(size: 11))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 46)
                        CompactIconButton(title: "下一张（→）", systemImage: "chevron.right") {
                            library.showNext()
                        }
                        .disabled(!library.canShowNext || cropMode)
                    }
                }
            }
            ToolbarItem(placement: .primaryAction) {
                CompactIconButton(
                    title: showInspector ? "隐藏编辑面板" : "显示编辑面板",
                    systemImage: "slider.horizontal.3",
                    isSelected: showInspector
                ) {
                    showInspector.toggle()
                }
            }
            ToolbarItem(placement: .primaryAction) {
                CompactIconButton(title: "设置桌面背景", systemImage: "desktopcomputer") {
                    showWallpaperSheet = true
                }
                .disabled(!editor.canExport || cropMode)
            }
            ToolbarItem(placement: .primaryAction) {
                Button("导出") { editor.chooseExportDestination() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .help("另存为…（⌘⇧S）")
                    .disabled(!editor.canExport || cropMode)
            }
        }
        .toolbarBackground(BreezePicAppearance.chrome, for: .windowToolbar)
        .toolbarBackground(.visible, for: .windowToolbar)
        .background(BreezePicAppearance.canvas)
        .background {
            WindowCloseGuard(confirmClose: editor.confirmDiscardChanges)
                .frame(width: 0, height: 0)
        }
        .font(.system(size: 12))
        .focusedSceneValue(\.breezePicCropMode, cropMode)
        .controlSize(.small)
        .navigationTitle(windowTitle)
        .task {
            library.restoreLastFolderIfNeeded()
            if let url = library.currentURL, editor.previewImage == nil {
                editor.load(url)
            }
        }
        .onChange(of: library.currentURL) {
            fitToWindow = true
            zoom = 1
            cropMode = false
            if let url = library.currentURL {
                editor.load(url)
            } else {
                editor.clear()
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard !cropMode else { return false }
            return library.openDroppedURLs(urls)
        } isTargeted: { targeted in
            isDropTargeted = targeted
        }
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(.tint, style: StrokeStyle(lineWidth: 4, dash: [10]))
                    .padding(12)
                    .allowsHitTesting(false)
            }
        }
        .alert(
            "BreezePic",
            isPresented: Binding(
                get: { presentedError != nil },
                set: { if !$0 { clearErrors() } }
            )
        ) {
            Button("好") {
                clearErrors()
            }
        } message: {
            Text(presentedError ?? "未知错误")
        }
        .sheet(isPresented: $showPhotosLibrary) {
            PhotosLibraryView(photos: photos)
                .environmentObject(library)
        }
        .sheet(isPresented: $showWallpaperSheet) {
            WallpaperSheet(editor: editor, wallpaper: wallpaper)
        }
    }

    @ViewBuilder
    private var viewer: some View {
        if let image = editor.previewImage {
            ZStack(alignment: .bottom) {
                ImageCanvas(
                    image: image,
                    pixelSize: editor.outputPixelSize,
                    fitToWindow: $fitToWindow,
                    zoom: $zoom,
                    cropMode: cropMode,
                    cropSelection: $cropSelection,
                    cropAspectRatio: cropAspect.normalizedRatio(imageSize: editor.outputPixelSize)
                )
                .help("捏合缩放 · 双击切换实际大小 · 空格拖动画面 · ⌘滚轮缩放")

                if cropMode {
                    cropControls
                        .padding(.bottom, 18)
                }
            }
            .contextMenu {
                Button {
                    showWallpaperSheet = true
                } label: {
                    Label("设置为桌面背景…", systemImage: "desktopcomputer")
                }
                .disabled(cropMode)
            }
        } else {
            ContentUnavailableView {
                Label("打开一张图片", systemImage: "photo.on.rectangle.angled")
            } description: {
                Text("选择图片或文件夹，也可以把图片拖到这里。")
            } actions: {
                HStack {
                    Button("打开图片…") {
                        library.chooseImage()
                    }
                    Button("打开文件夹…") {
                        library.chooseFolder()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var cropControls: some View {
        HStack(spacing: 10) {
            Picker("裁剪比例", selection: $cropAspect) {
                ForEach(CropAspectRatio.allCases) { aspect in
                    Text(aspect.rawValue).tag(aspect)
                }
            }
            .labelsHidden()
            .frame(width: 90)
            .help("裁剪比例")
            .onChange(of: cropAspect) {
                cropSelection = CropGeometry.fitted(
                    CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8),
                    aspect: cropAspect.normalizedRatio(imageSize: editor.outputPixelSize)
                )
            }

            Button("取消") {
                cropMode = false
            }
            .keyboardShortcut(.cancelAction)

            Button("应用裁剪") {
                editor.applyCrop(normalizedRect: cropSelection)
                if editor.errorMessage == nil {
                    cropMode = false
                }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
        }
        .padding(10)
        .background(.ultraThickMaterial, in: Capsule())
        .shadow(radius: 10)
    }

    private var statusBar: some View {
        HStack(spacing: 8) {
            CompactIconButton(
                title: showThumbnails ? "隐藏缩略图（⌘⇧T）" : "显示缩略图（⌘⇧T）",
                systemImage: "rectangle.split.3x1",
                isSelected: showThumbnails,
                size: 22
            ) { showThumbnails.toggle() }

            if let sourceDescription = library.sourceDescription {
                Label(sourceDescription, systemImage: "photo.stack")
                    .lineLimit(1)
            } else if let folder = library.folderURL {
                Label(folder.lastPathComponent, systemImage: "folder")
                    .lineLimit(1)
                    .help(folder.path)
            } else if let url = library.currentURL {
                Label(url.deletingLastPathComponent().lastPathComponent, systemImage: "doc")
                    .lineLimit(1)
                    .help("通过 Finder 打开单张图片；选择文件夹后可以连续翻页。")
            }

            if let exportURL = editor.lastExportURL {
                Label("已导出 \(exportURL.lastPathComponent)", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .lineLimit(1)
            } else if editor.hasUnexportedChanges {
                Label("已编辑，尚未导出", systemImage: "circle.fill")
                    .foregroundStyle(.orange)
            }

            if let message = wallpaper.lastAppliedMessage {
                Label(message, systemImage: "desktopcomputer")
                    .foregroundStyle(.green)
                    .lineLimit(1)
            }

            Spacer()

            let size = editor.outputPixelSize
            if size.width > 0, size.height > 0 {
                Text("\(Int(size.width)) × \(Int(size.height))")
            }
            if let metadata = library.metadata, metadata.fileSize > 0 {
                Text(ByteCountFormatter.string(
                    fromByteCount: metadata.fileSize,
                    countStyle: .file
                ))
            }

            if cropMode {
                Text("裁剪模式")
            }
            Divider().frame(height: 12)
            zoomControls
        }
        .lineLimit(1)
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 8)
        .frame(height: 26)
        .background(BreezePicAppearance.chrome)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(BreezePicAppearance.border)
                .frame(height: 1)
        }
    }

    private var zoomControls: some View {
        HStack(spacing: 2) {
            Button(fitToWindow ? "适应窗口" : "\(Int(zoom * 100))%") {
                fitToWindow = true
            }
            .frame(minWidth: 56, minHeight: 22)
            .monospacedDigit()
            .help("适应窗口")
            Button("1:1") {
                fitToWindow = false
                zoom = 1
            }
            .frame(width: 28, height: 22)
            .help("实际大小")
            CompactIconButton(title: "缩小", systemImage: "minus", size: 22) {
                fitToWindow = false
                zoom = max(zoom / 1.25, 0.1)
            }
            CompactIconButton(title: "放大", systemImage: "plus", size: 22) {
                fitToWindow = false
                zoom = min(zoom * 1.25, 8)
            }
        }
        .buttonStyle(.plain)
        .fixedSize()
        .disabled(editor.previewImage == nil || cropMode)
    }

    private var windowTitle: String {
        let name = library.currentURL?.lastPathComponent ?? "BreezePic"
        return editor.hasUnexportedChanges ? "\(name) — 已编辑" : name
    }

    private var presentedError: String? {
        editor.errorMessage
            ?? library.errorMessage
    }

    private func clearErrors() {
        editor.clearError()
        library.clearError()
        photos.clearError()
        wallpaper.clearMessages()
    }

    private func beginCrop() {
        guard editor.canEdit else { return }
        cropAspect = .free
        cropSelection = CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8)
        fitToWindow = true
        cropMode = true
    }
}

private struct CropModeFocusKey: FocusedValueKey {
    typealias Value = Bool
}

extension FocusedValues {
    var breezePicCropMode: Bool? {
        get { self[CropModeFocusKey.self] }
        set { self[CropModeFocusKey.self] = newValue }
    }
}
