import SwiftUI
import UIKit

/// 品牌标记，小尺寸使用留有更大内部空隙的轮廓。
struct OraculoWidgetMark: View {
    var size: CGFloat = 12
    /// 锁屏小尺寸下满不透明，避免发灰。
    var emphasized: Bool = false

    private var assetName: String {
        size <= 40 ? "WidgetMarkSmall" : "WidgetMark"
    }

    var body: some View {
        Group {
            if UIImage(named: assetName, in: .main, compatibleWith: nil) != nil {
                Image(assetName)
                    .renderingMode(.template)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .scaledToFit()
            } else {
                drawnPlaceholder
            }
        }
        .frame(width: size, height: size)
        .opacity(emphasized ? 1 : 0.92)
        .accessibilityHidden(true)
    }

    private var drawnPlaceholder: some View {
        ZStack {
            Circle()
                .strokeBorder(lineWidth: max(0.8, size * 0.1))
            Circle()
                .frame(width: size * 0.2, height: size * 0.2)
        }
    }
}
