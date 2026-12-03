import SwiftUI

struct CropSelectionOverlay: View {
    @Binding var selection: CGRect
    let aspectRatio: CGFloat?
    @State private var drag: CropDrag?

    private enum CropDrag {
        case draw(CGPoint)
        case move(CGRect, CGPoint)
        case resize(CGRect, CropHandle, CGPoint)
    }

    var body: some View {
        GeometryReader { proxy in
            let rect = CGRect(
                x: selection.minX * proxy.size.width, y: selection.minY * proxy.size.height,
                width: selection.width * proxy.size.width, height: selection.height * proxy.size.height
            )
            ZStack(alignment: .topLeading) {
                shade(size: proxy.size, hole: rect)
                    .fill(.black.opacity(0.52), style: FillStyle(eoFill: true))
                Rectangle()
                    .stroke(.white, lineWidth: 1)
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)
                grid(in: rect)
                    .stroke(.white.opacity(0.35), lineWidth: 0.5)
                ForEach(CropHandle.allCases, id: \.self) { handle in
                    Circle()
                        .fill(.white)
                        .stroke(.black.opacity(0.5), lineWidth: 1)
                        .frame(width: 9, height: 9)
                        .position(handle.point(in: rect))
                        .accessibilityLabel("调整裁剪\(handle.title)")
                }
                Text("拖动边角调整 · 框内移动 · 框外重选")
                    .font(.system(size: 11))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.65), in: Capsule())
                    .padding(10)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let point = normalized(value.location, size: proxy.size)
                    if drag == nil {
                        let start = normalized(value.startLocation, size: proxy.size)
                        if let handle = CropHandle.allCases.min(by: {
                            distance($0.point(in: rect), value.startLocation) < distance($1.point(in: rect), value.startLocation)
                        }), distance(handle.point(in: rect), value.startLocation) <= 14 {
                            drag = .resize(selection, handle, start)
                        } else if selection.contains(start) {
                            drag = .move(selection, start)
                        } else {
                            drag = .draw(CropGeometry.clamp(start))
                        }
                    }
                    switch drag {
                    case .draw(let start):
                        selection = CropGeometry.drawn(from: start, to: CropGeometry.clamp(point), aspect: aspectRatio)
                    case .move(let original, let start):
                        selection = CropGeometry.moved(original, by: CGSize(width: point.x - start.x, height: point.y - start.y))
                    case .resize(let original, let handle, let start):
                        let origin = handle.point(in: original)
                        selection = CropGeometry.resized(original, handle: handle, to: CGPoint(x: origin.x + point.x - start.x, y: origin.y + point.y - start.y), aspect: aspectRatio)
                    case nil: break
                    }
                }
                .onEnded { _ in drag = nil }
            )
        }
    }

    private func normalized(_ point: CGPoint, size: CGSize) -> CGPoint {
        CGPoint(x: point.x / max(size.width, 1), y: point.y / max(size.height, 1))
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

    private func shade(size: CGSize, hole: CGRect) -> Path {
        var path = Path()
        path.addRect(CGRect(origin: .zero, size: size))
        path.addRect(hole)
        return path
    }

    private func grid(in rect: CGRect) -> Path {
        var path = Path()
        for fraction in [CGFloat(1) / 3, CGFloat(2) / 3] {
            path.move(to: CGPoint(x: rect.minX + rect.width * fraction, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX + rect.width * fraction, y: rect.maxY))
            path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * fraction))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * fraction))
        }
        return path
    }
}
