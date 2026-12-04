import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

struct ScreenshotShareContent {
    let moment: OracleMoment
    let capturedAt: Date
    let timestampText: String
    let displayPhrase: String

    init(moment: OracleMoment, capturedAt: Date, timeZone: TimeZone = .current) {
        self.moment = moment
        self.capturedAt = capturedAt
        displayPhrase = Self.balancedPhrase(moment.phrase.text)

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy.MM.dd HH:mm:ss"
        timestampText = formatter.string(from: capturedAt)
    }

    private static func balancedPhrase(_ phrase: String) -> String {
        guard (10...18).contains(phrase.count),
              !phrase.contains(where: \.isWhitespace),
              phrase.unicodeScalars.contains(where: { (0x4E00...0x9FFF).contains($0.value) })
        else { return phrase }

        var boundaries: [String.Index] = []
        phrase.enumerateSubstrings(in: phrase.startIndex..., options: .byWords) { _, range, _, _ in
            var boundary = range.upperBound
            while boundary < phrase.endIndex, phrase[boundary].isPunctuation {
                boundary = phrase.index(after: boundary)
            }
            if boundary < phrase.endIndex { boundaries.append(boundary) }
        }
        guard let split = boundaries.min(by: {
            abs(phrase.distance(from: phrase.startIndex, to: $0) * 2 - phrase.count)
                < abs(phrase.distance(from: phrase.startIndex, to: $1) * 2 - phrase.count)
        }) else { return phrase }
        return "\(phrase[..<split])\n\(phrase[split...])"
    }
}

@MainActor
enum ScreenshotShareRenderer {
    private static let canvasSize = CGSize(width: 300, height: 400)

    static func render(
        _ content: ScreenshotShareContent,
        codeStyle: ScreenshotShareCodeStyle = .sunburst
    ) -> UIImage? {
        guard let code = ScreenshotShareCode(style: codeStyle, color: content.moment.nipponColor) else { return nil }
        let renderer = ImageRenderer(content: ScreenshotShareCard(content: content, code: code))
        renderer.proposedSize = ProposedViewSize(canvasSize)
        renderer.scale = 4
        renderer.isOpaque = false
        return renderer.uiImage
    }
}

enum ScreenshotShareCodeStyle {
    case standard
    case sunburst
}

private enum ScreenshotShareCode {
    case standard(ScreenshotQRCode)
    case sunburst(UIImage)

    init?(style: ScreenshotShareCodeStyle, color: NipponColor) {
        switch style {
        case .standard:
            guard let qrCode = ScreenshotQRCode(color: color) else { return nil }
            self = .standard(qrCode)
        case .sunburst:
            guard let image = UIImage(named: "ShareSunburstCode") else { return nil }
            self = .sunburst(image)
        }
    }
}

private struct ScreenshotQRCode {
    let image: UIImage
    let ink: UIColor
    let paper: UIColor

    init?(color: NipponColor) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        UIColor(color.swiftUIColor).getRed(&red, green: &green, blue: &blue, alpha: nil)

        let paperComponents: [CGFloat] = [red, green, blue].map { $0 * 0.1 + 0.9 }
        var inkComponents = [red, green, blue]
        let paperLuminance = Self.luminance(paperComponents)
        // Keep the card hue, deepening pale colors until the code has enough contrast.
        while (paperLuminance + 0.05) / (Self.luminance(inkComponents) + 0.05) < 4.5 {
            inkComponents = inkComponents.map { $0 * 0.94 }
        }
        ink = UIColor(red: inkComponents[0], green: inkComponents[1], blue: inkComponents[2], alpha: 1)
        paper = UIColor(red: paperComponents[0], green: paperComponents[1], blue: paperComponents[2], alpha: 1)

        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data("https://apps.apple.com/app/id6795958533".utf8)
        filter.correctionLevel = "H"
        guard let output = filter.outputImage else { return nil }
        let quietZone = CIImage(color: .white).cropped(to: output.extent.insetBy(dx: -4, dy: -4))
        let tint = CIFilter.falseColor()
        tint.inputImage = output.composited(over: quietZone)
        tint.color0 = CIColor(color: ink)
        tint.color1 = CIColor(color: paper)
        guard let tinted = tint.outputImage else { return nil }
        let scaled = tinted.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        guard let cgImage = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
        image = UIImage(cgImage: cgImage)
    }

    private static func luminance(_ components: [CGFloat]) -> CGFloat {
        let linear = components.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return linear[0] * 0.2126 + linear[1] * 0.7152 + linear[2] * 0.0722
    }
}

private struct ScreenshotShareCard: View {
    let content: ScreenshotShareContent
    let code: ScreenshotShareCode

    private let cornerRadius: CGFloat = 16
    private let qrSide: CGFloat = 40
    private var codeCenter: CGPoint {
        switch code {
        case .standard: return CGPoint(x: 270, y: 370)
        case .sunburst: return CGPoint(x: 150, y: 359.5)
        }
    }
    private var color: NipponColor { content.moment.nipponColor }

    var body: some View {
        ZStack {
            color.swiftUIColor

            VStack(spacing: 13) {
                OraculoTypography.phraseText(content.displayPhrase, size: 26)
                    .foregroundStyle(color.primaryTextColor)
                    .lineSpacing(9)
                    .lineLimit(4)
                    .minimumScaleFactor(0.7)

                if !content.moment.phrase.textEn.isEmpty {
                    OraculoTypography.latinText(content.moment.phrase.textEn, size: 11, weight: .light)
                        .foregroundStyle(color.secondaryTextColor)
                        .lineSpacing(4)
                        .lineLimit(4)
                        .minimumScaleFactor(0.8)
                }
            }
            .multilineTextAlignment(.center)
            .frame(width: 248, height: 184)
            .position(x: 150, y: 400 * 0.382)

            OraculoTypography.latinText(content.timestampText, size: 11, weight: .light)
                .foregroundStyle(color.secondaryTextColor)
                .position(x: 150, y: 326)

            downloadCode
                .frame(width: qrSide, height: qrSide)
                .position(codeCenter)
        }
        .frame(width: 300, height: 400)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .circular))
        .environment(\.dynamicTypeSize, .medium)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private var downloadCode: some View {
        switch code {
        case .standard(let qrCode):
            ZStack {
                Image(uiImage: qrCode.image)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: qrSide, height: qrSide)

                Image("ShareQRCodeMark")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 6.5, height: 6.5)
                    .foregroundStyle(Color(uiColor: qrCode.ink))
                    .padding(1)
                    .background(Color(uiColor: qrCode.paper))
            }
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .circular))
        case .sunburst(let image):
            ZStack {
                Image(uiImage: image)
                    .renderingMode(.template)
                    .resizable()
                    .interpolation(.high)

                Image("ShareQRCodeMark")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: qrSide * 176 / 600, height: qrSide * 176 / 600)
            }
            .foregroundStyle(color.primaryTextColor)
            .compositingGroup()
            .opacity(0.8)
        }
    }
}
