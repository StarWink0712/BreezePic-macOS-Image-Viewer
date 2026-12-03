<div align="center">
  <img src="BreezePic/Brand/BreezePicIconSource-1024.png" width="160" alt="BreezePic icon">
  <h1>BreezePic</h1>
  <p>A lightweight, local-first image viewer and photo editor for macOS.</p>
  <p>轻量级 macOS 看图与图片编辑工具。</p>
</div>

> **Project status: Alpha · Source only**
> BreezePic currently does not provide an official DMG or other prebuilt binary. Run it locally with Command Line Tools or Xcode.
BreezePic 是一个使用 SwiftUI、AppKit、Core Image 和 PhotoKit 开发的原生 macOS 看图工具。它可以浏览文件夹中的图片、读取本机系统照片、完成常用编辑，并将当前图片设置为桌面背景。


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

### run

1. 克隆仓库：

   ```bash
   git clone https://github.com/StarWink0712/BreezePic-macOS-Image-Viewer.git
   cd BreezePic-macOS-Image-Viewer
   ```

2. 编译并启动：

   ```bash
   ./scripts/run-local.sh
   ```

在 `build/BreezePic.app` 创建本地运行所需的最小应用结构，并进行 ad-hoc 签名。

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
