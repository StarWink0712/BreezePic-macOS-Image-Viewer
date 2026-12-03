import SwiftUI

struct EditInspector: View {
    @ObservedObject var editor: ImageEditorModel
    let beginCrop: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 4) {
                    Text("编辑图片")
                        .font(.system(size: 12, weight: .semibold))
                    if editor.hasUnexportedChanges {
                        Circle()
                            .fill(BreezePicAppearance.accent)
                            .frame(width: 5, height: 5)
                            .accessibilityLabel("尚未导出")
                            .help("已编辑，尚未导出")
                    }
                    Spacer(minLength: 0)
                    CompactIconButton(title: "撤销（⌘Z）", systemImage: "arrow.uturn.backward", size: 24) {
                        editor.undo()
                    }
                    .disabled(!editor.canUndo)
                    CompactIconButton(title: "重做（⌘⇧Z）", systemImage: "arrow.uturn.forward", size: 24) {
                        editor.redo()
                    }
                    .disabled(!editor.canRedo)
                }

                transformSection
                Divider()
                adjustmentSection
                Divider()
                Button("恢复原图") {
                    editor.resetAll()
                }
                .frame(maxWidth: .infinity)
                .disabled(!editor.isDirty)
            }
            .padding(12)
        }
        .frame(width: 196)
        .background(BreezePicAppearance.panel)
    }

    private var transformSection: some View {
        HStack(spacing: 4) {
            CompactIconButton(title: "向左旋转", systemImage: "rotate.left") {
                editor.rotateCounterclockwise()
            }
            CompactIconButton(title: "向右旋转", systemImage: "rotate.right") {
                editor.rotateClockwise()
            }
            CompactIconButton(title: "水平翻转", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right") {
                editor.flipHorizontal()
            }
            CompactIconButton(title: "垂直翻转", systemImage: "arrow.up.and.down.righttriangle.up.righttriangle.down") {
                editor.flipVertical()
            }
            CompactIconButton(title: "裁剪", systemImage: "crop") {
                beginCrop()
            }
        }
        .disabled(!editor.canEdit)
    }

    private var adjustmentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("调色")
                    .font(.system(size: 12, weight: .medium))
                Spacer()
                Button("重置") {
                    editor.resetAdjustments()
                }
                .buttonStyle(.link)
                .disabled(!editor.canEdit)
            }

            adjustmentRow(
                title: "亮度",
                value: $editor.brightness,
                range: -1...1,
                displayValue: String(format: "%+.2f", editor.brightness)
            )
            adjustmentRow(
                title: "对比度",
                value: $editor.contrast,
                range: 0.25...2,
                displayValue: String(format: "%.2f", editor.contrast)
            )
            adjustmentRow(
                title: "饱和度",
                value: $editor.saturation,
                range: 0...2,
                displayValue: String(format: "%.2f", editor.saturation)
            )
            adjustmentRow(
                title: "色温",
                value: $editor.temperature,
                range: -1...1,
                displayValue: String(format: "%+.2f", editor.temperature)
            )
        }
        .disabled(!editor.canEdit)
    }

    private func adjustmentRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        displayValue: String
    ) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(displayValue)
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(
                value: value,
                in: range,
                onEditingChanged: editor.adjustmentEditingChanged
            )
        }
    }
}
