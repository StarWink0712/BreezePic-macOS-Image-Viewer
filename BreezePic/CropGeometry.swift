import Foundation

enum CropAspectRatio: String, CaseIterable, Identifiable {
    case free = "自由"
    case original = "原图"
    case square = "1:1"
    case fourThree = "4:3"
    case sixteenNine = "16:9"

    var id: Self { self }

    func normalizedRatio(imageSize: CGSize) -> CGFloat? {
        let imageRatio = imageSize.width / imageSize.height
        switch self {
        case .free: return nil
        case .original: return 1
        case .square: return 1 / imageRatio
        case .fourThree: return (4.0 / 3.0) / imageRatio
        case .sixteenNine: return (16.0 / 9.0) / imageRatio
        }
    }
}

enum CropHandle: CaseIterable {
    case topLeft, top, topRight, right, bottomRight, bottom, bottomLeft, left

    var title: String {
        switch self {
        case .topLeft: return "左上角"
        case .top: return "上边缘"
        case .topRight: return "右上角"
        case .right: return "右边缘"
        case .bottomRight: return "右下角"
        case .bottom: return "下边缘"
        case .bottomLeft: return "左下角"
        case .left: return "左边缘"
        }
    }

    func point(in rect: CGRect) -> CGPoint {
        switch self {
        case .topLeft: return CGPoint(x: rect.minX, y: rect.minY)
        case .top: return CGPoint(x: rect.midX, y: rect.minY)
        case .topRight: return CGPoint(x: rect.maxX, y: rect.minY)
        case .right: return CGPoint(x: rect.maxX, y: rect.midY)
        case .bottomRight: return CGPoint(x: rect.maxX, y: rect.maxY)
        case .bottom: return CGPoint(x: rect.midX, y: rect.maxY)
        case .bottomLeft: return CGPoint(x: rect.minX, y: rect.maxY)
        case .left: return CGPoint(x: rect.minX, y: rect.midY)
        }
    }
}

enum CropGeometry {
    private static let minimum: CGFloat = 0.02

    static func clamp(_ point: CGPoint) -> CGPoint {
        CGPoint(x: min(max(point.x, 0), 1), y: min(max(point.y, 0), 1))
    }

    static func fitted(_ rect: CGRect, aspect: CGFloat?) -> CGRect {
        guard let aspect else { return rect }
        let width = min(rect.width, rect.height * aspect)
        let height = width / aspect
        return CGRect(x: rect.midX - width / 2, y: rect.midY - height / 2, width: width, height: height)
    }

    static func moved(_ rect: CGRect, by delta: CGSize) -> CGRect {
        CGRect(
            x: min(max(rect.minX + delta.width, 0), 1 - rect.width),
            y: min(max(rect.minY + delta.height, 0), 1 - rect.height),
            width: rect.width, height: rect.height
        )
    }

    static func drawn(from start: CGPoint, to end: CGPoint, aspect: CGFloat?) -> CGRect {
        anchored(
            at: start, toward: end,
            xDirection: end.x >= start.x ? 1 : -1,
            yDirection: end.y >= start.y ? 1 : -1,
            aspect: aspect
        )
    }

    static func resized(_ rect: CGRect, handle: CropHandle, to point: CGPoint, aspect: CGFloat?) -> CGRect {
        switch handle {
        case .topLeft, .topRight, .bottomLeft, .bottomRight:
            let isLeft = handle == .topLeft || handle == .bottomLeft
            let isTop = handle == .topLeft || handle == .topRight
            return anchored(
                at: CGPoint(x: isLeft ? rect.maxX : rect.minX, y: isTop ? rect.maxY : rect.minY),
                toward: point, xDirection: isLeft ? -1 : 1, yDirection: isTop ? -1 : 1,
                aspect: aspect
            )
        case .left, .right:
            let isLeft = handle == .left
            let anchor = isLeft ? rect.maxX : rect.minX
            let available = isLeft ? anchor : 1 - anchor
            let maximum = aspect.map { min(available, 2 * min(rect.midY, 1 - rect.midY) * $0) } ?? available
            let lower = aspect.map { max(minimum, minimum * $0) } ?? minimum
            let width = min(max((point.x - anchor) * (isLeft ? -1 : 1), lower), maximum)
            let height = aspect.map { width / $0 } ?? rect.height
            return CGRect(x: isLeft ? anchor - width : anchor, y: rect.midY - height / 2, width: width, height: height)
        case .top, .bottom:
            let isTop = handle == .top
            let anchor = isTop ? rect.maxY : rect.minY
            let available = isTop ? anchor : 1 - anchor
            let maximum = aspect.map { min(available, 2 * min(rect.midX, 1 - rect.midX) / $0) } ?? available
            let lower = aspect.map { max(minimum, minimum / $0) } ?? minimum
            let height = min(max((point.y - anchor) * (isTop ? -1 : 1), lower), maximum)
            let width = aspect.map { height * $0 } ?? rect.width
            return CGRect(x: rect.midX - width / 2, y: isTop ? anchor - height : anchor, width: width, height: height)
        }
    }

    private static func anchored(
        at anchor: CGPoint, toward point: CGPoint,
        xDirection: CGFloat, yDirection: CGFloat, aspect: CGFloat?
    ) -> CGRect {
        let availableWidth = xDirection > 0 ? 1 - anchor.x : anchor.x
        let availableHeight = yDirection > 0 ? 1 - anchor.y : anchor.y
        var width = max((point.x - anchor.x) * xDirection, minimum)
        var height = max((point.y - anchor.y) * yDirection, minimum)
        if let aspect {
            width = min(max(width, height * aspect), min(availableWidth, availableHeight * aspect))
            height = width / aspect
        } else {
            width = min(width, availableWidth)
            height = min(height, availableHeight)
        }
        return CGRect(
            x: xDirection > 0 ? anchor.x : anchor.x - width,
            y: yDirection > 0 ? anchor.y : anchor.y - height,
            width: width, height: height
        )
    }
}
