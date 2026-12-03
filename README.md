<div align="center">
  <img src="BreezePic/Brand/BreezePicIconSource-1024.png" width="160" alt="BreezePic icon">
  <h1>BreezePic</h1>
  <p>A lightweight, local-first image viewer and photo editor for macOS.</p>
  <p>轻量、本地优先的 macOS 看图与图片编辑工具。</p>
</div>

> **Project status: Alpha · Source only**
> BreezePic currently does not provide an official DMG or other prebuilt binary. Run it locally with Command Line Tools or Xcode.
BreezePic 是一个使用 SwiftUI、AppKit、Core Image 和 PhotoKit 开发的原生 macOS 看图工具。它可以浏览文件夹中的图片、读取本机系统照片、完成常用编辑，并将当前图片设置为桌面背景。

项目坚持本地优先：不上传图片，不主动下载 iCloud 原图，编辑过程也不会覆盖原文件。

### 功能

- 打开单张图片或扫描整个文件夹
- PNG、JPEG、HEIC 及 macOS 可识别的常见图片格式
- 上一张、下一张、方向键翻页和 Finder 拖放
- 可折叠的文件夹缩略图条，点击跳转并跟随当前图片
- 适应窗口、1:1、捏合缩放、双击切换和空格拖动画面
- 旋转、水平/垂直翻转；自由、原图、1:1、4:3、16:9 裁剪比例
- 裁剪框支持拖动角点、边缘、框内移动和框外重选
- 亮度、对比度、饱和度和色温调节
- 最多 30 步撤销与重做
- 另存为 PNG、JPEG 或 HEIC，不覆盖原图
- 切换图片、关闭窗口或退出前提醒导出未保存的修改
- 浏览最近 500 张本机系统照片
- 设置全部或指定显示器的桌面背景
- 使用安全书签恢复上次选择的图片文件夹
- 可从 Finder 的“打开方式”启动

### 隐私与权限

- BreezePic 不会在启动时请求照片权限。
- 只有主动点击“系统照片”并选择允许后，macOS 才会显示授权窗口。
- 授权结果由 macOS 保存，正常情况下不需要重复确认。
- PhotoKit 的缩略图和原图请求均设置为 `isNetworkAccessAllowed = false`。
- 仅存在于 iCloud 的照片不会被下载，需要先在系统“照片”应用中下载到本机。
- 从系统照片打开图片时，BreezePic 会在自己的 Application Support 目录保存本地副本，系统照片原件保持不变。

### 环境要求

- macOS 14.0 或更高版本
- Xcode Command Line Tools（`xcode-select --install`）或 Xcode 16 及以上版本
- 命令行本地运行不需要 Apple Account 或付费开发者会员

### 从源码运行

1. 克隆仓库：

   ```bash
   git clone https://github.com/StarWink0712/BreezePic-macOS-Image-Viewer.git
   cd BreezePic-macOS-Image-Viewer
   ```

2. 编译并启动：

   ```bash
   ./scripts/run-local.sh
   ```

脚本使用系统 Swift 编译器，在 `build/BreezePic.app` 创建本地运行所需的最小应用结构，并进行 ad-hoc 签名。它不生成安装包、不安装到 `/Applications`，也不做公证。`.app` 中的权限声明用于 macOS 照片授权；仅在界面中主动请求访问时才弹出授权窗口。

只编译可用 `./scripts/run-local.sh --build-only`；打开指定图片或文件夹可用 `./scripts/run-local.sh /绝对路径/图片.png`。修改源码后重新运行脚本即可。重新生成相纸图标可用 `swift scripts/render-icon.swift`。

运行行为测试可用 `./scripts/test-local.sh`。测试使用临时生成的图片，覆盖图片切换保护、裁剪几何、画布缩放与拖动、窗口关闭代理和缩略图解码，不读取系统照片。

也可以使用 Xcode 打开 `BreezePic.xcodeproj`，在 **Signing & Capabilities** 选择自己的免费 Personal Team 和唯一 Bundle Identifier，再按 `Command-R`。本地运行无需购买 Apple Developer Program；Developer ID 签名和公证用于正式分发，不属于本地开发流程。

### 快捷键

| 操作 | 快捷键 |
| --- | --- |
| 打开图片 | `Command-O` |
| 打开文件夹 | `Command-Shift-O` |
| 上一张 / 下一张 | `←` / `→` |
| 显示 / 隐藏缩略图 | `Command-Shift-T` |
| 适应窗口 / 实际大小 | 双击图片 |
| 围绕鼠标缩放 | 捏合，或 `Command` / `Option` + 滚轮 |
| 平移放大后的画面 | 按住空格拖动 |
| 撤销 | `Command-Z` |
| 重做 | `Command-Shift-Z` |
| 另存为 | `Command-Shift-S` |

### 主要模块

| 模块 | 职责 |
| --- | --- |
| `ImageLibrary` | 文件夹扫描、图片切换、安全书签与 Finder 文件访问 |
| `ImageEditorModel` | Core Image 编辑管线、撤销重做和完整分辨率导出 |
| `PhotosLibraryModel` | PhotoKit 授权、本机缩略图与照片导入 |
| `WallpaperManager` | 多显示器桌面背景设置 |
| `ContentView` | 主窗口、工具栏、状态栏和各模块协调 |

### 当前限制

- 文件夹扫描只读取当前目录，不递归子目录。
- 系统照片最多显示最近 500 张，暂不支持相册分类和搜索。
- 不下载 iCloud 原图。
- JPEG 导出质量固定为 92%。
- 超大图片的预览渲染仍可能短暂占用主线程。
- 当前不是 Developer ID 公证分发版本。

开发计划和已完成版本见 [ROADMAP.md](ROADMAP.md)。欢迎提交 Issue 和 Pull Request，参与前可阅读 [CONTRIBUTING.md](CONTRIBUTING.md)。

---

## English

BreezePic is a native macOS image viewer built with SwiftUI, AppKit, Core Image, and PhotoKit. It browses images in folders, opens locally available Photos library assets, provides common editing tools, and can set the current image as the desktop wallpaper.

The project is local-first: it does not upload images, does not download iCloud originals, and never overwrites the source image during editing.

### Features

- Open a single image or scan a folder
- PNG, JPEG, HEIC, and other formats supported by macOS
- Previous/next navigation, arrow-key browsing, and Finder drag and drop
- Collapsible folder thumbnail strip with selection tracking and click-to-open
- Fit to window, 1:1 view, pinch zoom, double-click toggle, and Space-drag panning
- Rotate, horizontal/vertical flip, and freeform, original, 1:1, 4:3, or 16:9 crop
- Resize crops from corners or edges, move the selection, or draw a new selection outside it
- Brightness, contrast, saturation, and temperature controls
- Up to 30 undo and redo steps
- Export as PNG, JPEG, or HEIC without overwriting the original
- Prompt to export unexported edits before switching images, closing a window, or quitting
- Browse the 500 most recent locally available Photos assets
- Set the wallpaper for all displays or a selected display
- Restore the last selected folder with a security-scoped bookmark
- Open images through Finder's **Open With** menu

### Privacy and permissions

- BreezePic does not request Photos access at launch.
- macOS prompts only after you open **System Photos** and explicitly request access.
- macOS persists the authorization decision, so it normally does not ask again.
- Both thumbnail and full-image PhotoKit requests use `isNetworkAccessAllowed = false`.
- iCloud-only originals are not downloaded. Download them in Apple Photos first if needed.
- Opening a Photos asset creates a local copy inside BreezePic's Application Support directory; the Photos library original remains unchanged.

### Requirements

- macOS 14.0 or later
- Xcode Command Line Tools (`xcode-select --install`) or Xcode 16 or later
- No Apple Account or paid developer membership is needed for the command-line workflow

### Build from source

1. Clone the repository:

   ```bash
   git clone https://github.com/StarWink0712/BreezePic-macOS-Image-Viewer.git
   cd BreezePic-macOS-Image-Viewer
   ```

2. Build and launch:

   ```bash
   ./scripts/run-local.sh
   ```

The script uses the system Swift compiler, creates a minimal local app at `build/BreezePic.app`, and applies an ad-hoc signature. It does not create an installer, install into `/Applications`, or notarize the app. The bundle includes the declarations needed for macOS Photos authorization; access is requested only when you explicitly ask for it in the UI.

Use `./scripts/run-local.sh --build-only` to build without launching, or `./scripts/run-local.sh /absolute/path/image.png` to open an image or folder. Rerun the script after source changes. To regenerate the paper icon, run `swift scripts/render-icon.swift`.

Run `./scripts/test-local.sh` for behavior tests. They generate temporary image fixtures and cover navigation protection, crop geometry, canvas zoom and panning, window-close delegation, and thumbnail decoding without accessing System Photos.

Alternatively, open `BreezePic.xcodeproj` in Xcode, select your free Personal Team and a unique Bundle Identifier in **Signing & Capabilities**, and press `Command-R`. Local development does not require Apple Developer Program membership. Developer ID signing and notarization are distribution steps, not part of this local workflow.

### Keyboard shortcuts

| Action | Shortcut |
| --- | --- |
| Open image | `Command-O` |
| Open folder | `Command-Shift-O` |
| Previous / next | `←` / `→` |
| Show / hide thumbnails | `Command-Shift-T` |
| Fit / actual size | Double-click the image |
| Zoom around the pointer | Pinch, or `Command` / `Option` + scroll wheel |
| Pan a zoomed image | Hold Space and drag |
| Undo | `Command-Z` |
| Redo | `Command-Shift-Z` |
| Save As | `Command-Shift-S` |

### Architecture

| Component | Responsibility |
| --- | --- |
| `ImageLibrary` | Folder scanning, navigation, security-scoped bookmarks, and Finder file access |
| `ImageEditorModel` | Core Image pipeline, history, and full-resolution export |
| `PhotosLibraryModel` | PhotoKit authorization, local thumbnails, and asset import |
| `WallpaperManager` | Multi-display desktop wallpaper configuration |
| `ContentView` | Main window, toolbar, status bar, and feature coordination |

### Known limitations

- Folder scanning is not recursive.
- System Photos currently shows up to 500 recent assets without album grouping or search.
- iCloud originals are never downloaded.
- JPEG export quality is fixed at 92%.
- Very large images may briefly block the main thread while rendering a preview.
- The project is not distributed as a Developer ID-notarized binary.

See [ROADMAP.md](ROADMAP.md) for progress and planned work. Issues and pull requests are welcome; please read [CONTRIBUTING.md](CONTRIBUTING.md) before contributing.

## License

BreezePic is available under the [MIT License](LICENSE).
