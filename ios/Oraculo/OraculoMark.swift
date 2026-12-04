import SwiftUI
import UIKit

/// 长按交互保留原有层叠印记，与其他位置的单色品牌标志独立。
struct OraculoMark: View {
    var size: CGFloat = 20

    var body: some View {
        Group {
            if UIImage(named: "ChargeMark", in: .main, compatibleWith: nil) != nil {
                Image("ChargeMark")
                    .renderingMode(.original)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .scaledToFit()
            } else {
                drawnPlaceholder
            }
        }
        .frame(width: size, height: size)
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
