import SwiftUI
import UIKit

struct ScreenshotSharePreview: Identifiable {
    let id = UUID()
    let content: ScreenshotShareContent
    let image: UIImage
    let pngData: Data
}

@MainActor
final class ScreenshotShareController: ObservableObject {
    @Published var preview: ScreenshotSharePreview?
    @Published var preparationFailed = false

    func prepare(
        moment: OracleMoment,
        capturedAt: Date,
        canPresent: Bool,
        codeStyle: ScreenshotShareCodeStyle = .sunburst
    ) {
        guard canPresent, preview == nil, !preparationFailed else { return }
        let content = ScreenshotShareContent(moment: moment, capturedAt: capturedAt)
        guard let image = ScreenshotShareRenderer.render(content, codeStyle: codeStyle), let data = image.pngData() else {
            preparationFailed = true
            return
        }
        preview = ScreenshotSharePreview(content: content, image: image, pngData: data)
    }
}
