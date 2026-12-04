import CoreImage
import Photos
import SwiftUI
import XCTest
import UIKit
import Vision
@testable import Oraculo

@MainActor
final class ScreenshotShareTests: XCTestCase {
    func testMainPageInstallsOneThreeFingerDownSwipeWithoutDelayingSingleTouches() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = try XCTUnwrap(scene.windows.first(where: \.isKeyWindow))
        try await Task.sleep(for: .milliseconds(300))

        let swipes = (window.gestureRecognizers ?? [])
            .compactMap { $0 as? UISwipeGestureRecognizer }
            .filter { $0.direction == .down && $0.numberOfTouchesRequired == 3 }
        XCTAssertEqual(swipes.count, 1, "The main page needs one three-finger downward share gesture.")
        let swipe = try XCTUnwrap(swipes.first)
        XCTAssertTrue(swipe.isEnabled)
        XCTAssertFalse(swipe.delaysTouchesBegan)
        XCTAssertFalse(swipe.delaysTouchesEnded)
    }

    func testShareSwipeDetachesWhenItsViewLeavesTheWindowAndDoesNotDuplicateOnRemount() {
        let firstWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let secondWindow = UIWindow(frame: firstWindow.frame)
        let view = ThreeFingerShareGestureView(frame: firstWindow.bounds)
        firstWindow.addSubview(view)
        XCTAssertTrue(view.swipeRecognizer.view === firstWindow)

        view.removeFromSuperview()
        XCTAssertNil(view.swipeRecognizer.view)
        XCTAssertFalse((firstWindow.gestureRecognizers ?? []).contains(view.swipeRecognizer))

        secondWindow.addSubview(view)
        view.didMoveToWindow()
        XCTAssertTrue(view.swipeRecognizer.view === secondWindow)
        XCTAssertEqual((secondWindow.gestureRecognizers ?? []).filter { $0 === view.swipeRecognizer }.count, 1)
        view.removeFromSuperview()
        XCTAssertNil(view.swipeRecognizer.view)
    }

    func testShareSwipeFiltersContentBoundsAndSuspendsForModalsThenRecovers() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let originalWindow = scene.windows.first(where: \.isKeyWindow)
        let window = UIWindow(windowScene: scene)
        let host = UIViewController()
        window.rootViewController = host
        window.makeKeyAndVisible()
        defer {
            host.dismiss(animated: false)
            window.isHidden = true
            originalWindow?.makeKeyAndVisible()
        }
        let view = ThreeFingerShareGestureView(frame: CGRect(x: 40, y: 80, width: 250, height: 400))
        host.view.addSubview(view)
        let inside = ShareGestureTouch(point: CGPoint(x: 125, y: 200))
        let outside = ShareGestureTouch(point: CGPoint(x: 260, y: 200))
        let swipe = view.swipeRecognizer
        XCTAssertTrue(view.gestureRecognizer(swipe, shouldReceive: inside))
        XCTAssertFalse(view.gestureRecognizer(swipe, shouldReceive: outside))
        swipe.isEnabled = false
        XCTAssertFalse(view.gestureRecognizer(swipe, shouldReceive: inside))
        swipe.isEnabled = true
        XCTAssertTrue(view.gestureRecognizer(swipe, shouldReceive: inside))

        await withCheckedContinuation { continuation in
            host.present(UIViewController(), animated: false) { continuation.resume() }
        }
        XCTAssertNotNil(host.presentedViewController)
        XCTAssertFalse(view.gestureRecognizer(swipe, shouldReceive: inside))
        await withCheckedContinuation { continuation in
            host.dismiss(animated: false) { continuation.resume() }
        }
        XCTAssertNil(host.presentedViewController)
        XCTAssertTrue(view.gestureRecognizer(swipe, shouldReceive: inside))
    }

    func testThreeFingerShareUsesTheCardFlowWithoutASystemScreenshotOrPhotoPermission() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let originalWindow = scene.windows.first(where: \.isKeyWindow)
        let window = UIWindow(windowScene: scene)
        let session = OracleSessionModel()
        let host = UIHostingController(
            rootView: ContentView(session: session).environment(\.scenePhase, .active)
        )
        window.rootViewController = host
        window.makeKeyAndVisible()
        defer {
            window.isHidden = true
            window.rootViewController = nil
            originalWindow?.makeKeyAndVisible()
        }
        try await Task.sleep(for: .milliseconds(300))
        let view = try XCTUnwrap(findShareGestureView(in: host.view))
        let permissionBefore = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        let screenshot = expectation(description: "The gesture must not generate a system screenshot")
        screenshot.isInverted = true
        let observer = NotificationCenter.default.addObserver(
            forName: UIApplication.userDidTakeScreenshotNotification, object: nil, queue: .main
        ) { _ in screenshot.fulfill() }
        defer { NotificationCenter.default.removeObserver(observer) }

        view.handleSwipe(RecognizedShareSwipe())
        await fulfillment(of: [screenshot], timeout: 0.7)

        XCTAssertFalse(view.swipeRecognizer.isEnabled, "The visible preview must suspend its trigger gesture.")
        XCTAssertEqual(PHPhotoLibrary.authorizationStatus(for: .addOnly), permissionBefore)
        XCTAssertNil(host.presentedViewController)
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        try VNImageRequestHandler(cgImage: XCTUnwrap(image.cgImage)).perform([request])
        let text = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy.MM.dd"
        XCTAssertTrue(text.contains(formatter.string(from: .now)), "The share card timestamp must be visible: \(text)")
        let attachment = XCTAttachment(image: image)
        attachment.name = "three-finger-share-preview"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testNormalScreenshotUsesTheCenteredRadialCodeWithoutASpecialLaunchMode() throws {
        let content = makeContent()
        let controller = ScreenshotShareController()
        controller.prepare(moment: content.moment, capturedAt: content.capturedAt, canPresent: true)
        let preview = try XCTUnwrap(controller.preview)
        let image = try XCTUnwrap(preview.image.cgImage)
        let background = try rgba(in: image, x: 600, y: 120)
        var inkPixels = 0
        for y in stride(from: 1358, through: 1517, by: 4) {
            for x in stride(from: 520, through: 679, by: 4) {
                if try rgba(in: image, x: x, y: y) != background { inkPixels += 1 }
            }
        }
        XCTAssertGreaterThan(inkPixels, 100, "A normal screenshot must contain the centered download stamp.")
        XCTAssertEqual(
            try rgba(in: image, x: 1080, y: 1405), background,
            "A normal screenshot must not retain the old square QR backing."
        )
    }

    func testStandardFallbackExportHasTransparentRoundedCornersAndReadableDownloadCode() throws {
        let content = makeContent()
        let image = try XCTUnwrap(ScreenshotShareRenderer.render(content, codeStyle: .standard))
        let png = try XCTUnwrap(image.pngData())
        let decoded = try XCTUnwrap(UIImage(data: png)?.cgImage)

        XCTAssertEqual(decoded.width, 1200)
        XCTAssertEqual(decoded.height, 1600)
        XCTAssertEqual(try alpha(in: decoded, x: 0, y: 0), 0)
        XCTAssertEqual(try alpha(in: decoded, x: 1199, y: 0), 0)
        XCTAssertEqual(try alpha(in: decoded, x: 0, y: 1599), 0)
        XCTAssertEqual(try alpha(in: decoded, x: 1199, y: 1599), 0)
        XCTAssertEqual(try alpha(in: decoded, x: 600, y: 800), 255)
        try assertDownloadCode(in: decoded)

        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = "screenshot-share-1200x1600"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testExportPreservesBothLanguagesAndFrozenScreenshotTime() throws {
        let content = makeContent()
        XCTAssertEqual(content.timestampText, "2026.12.02 16:05:07")

        let image = try XCTUnwrap(ScreenshotShareRenderer.render(content)?.cgImage)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        try VNImageRequestHandler(cgImage: image).perform([request])
        let text = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")

        XCTAssertTrue(text.contains("好事"), text)
        XCTAssertTrue(text.contains("Good things"), text)
        XCTAssertTrue(text.contains("2026.12.02"), text)
        XCTAssertTrue(text.contains("16:05:07"), text)
        XCTAssertFalse(text.contains("换一句"), text)
        XCTAssertFalse(text.contains("长按"), text)
        XCTAssertFalse(text.contains("App Store"), text)
        XCTAssertFalse(text.contains("Oraculo"), text)
        XCTAssertFalse(text.contains("二维码下载"), text)
    }

    func testStandardFallbackKeepsDarkAndLongPhraseCardsReadableAfterDownsizing() throws {
        let content = makeContent(
            phrase: Phrase(
                id: "long",
                text: "把日子过成自己喜欢的样子",
                textEn: "Let the days unfold into a life that feels like your own.",
                layer: "anchor",
                emotionTheme: "light_comfort"
            ),
            color: NipponColor(
                id: "dark",
                name: "test",
                cname: "",
                hex: "1B504D",
                foreground: "light",
                family: "green"
            )
        )
        let lines = content.displayPhrase.split(separator: "\n")
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(lines.joined(), content.moment.phrase.text)
        XCTAssertLessThanOrEqual(abs(try XCTUnwrap(lines.first).count - XCTUnwrap(lines.last).count), 2)
        let image = try XCTUnwrap(ScreenshotShareRenderer.render(content, codeStyle: .standard))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let reduced = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 800), format: format).image { _ in
            image.draw(in: CGRect(x: 0, y: 0, width: 600, height: 800))
        }
        try assertDownloadCode(in: XCTUnwrap(reduced.cgImage))
        let attachment = XCTAttachment(image: image)
        attachment.name = "screenshot-share-long-dark"
        attachment.lifetime = .keepAlways
        add(attachment)

        let preview = ScreenshotSharePreview(
            content: content, image: image, pngData: try XCTUnwrap(image.pngData())
        )
        let compactRenderer = ImageRenderer(
            content: ScreenshotShareSheet(preview: preview, onClose: {})
                .frame(width: 320, height: 480)
                .background(content.moment.nipponColor.swiftUIColor)
        )
        compactRenderer.scale = 2
        let compact = XCTAttachment(image: try XCTUnwrap(compactRenderer.uiImage))
        compact.name = "screenshot-share-compact-preview"
        compact.lifetime = .keepAlways
        add(compact)
    }

    func testStandardFallbackKeepsContinuousColorAndReadableCodesAcrossLightAndDarkColors() throws {
        let colors = [
            NipponColor.fallback,
            NipponColor(id: "green", name: "", cname: "", hex: "1B504D", foreground: "light", family: "green"),
            NipponColor(id: "pale", name: "", cname: "", hex: "F8C3CD", foreground: "dark", family: "pink"),
            NipponColor(id: "yellow", name: "", cname: "", hex: "FBE251", foreground: "dark", family: "yellow"),
            NipponColor(id: "white", name: "", cname: "", hex: "FFFFFB", foreground: "dark", family: "gray")
        ]
        for color in colors {
            let image = try XCTUnwrap(ScreenshotShareRenderer.render(makeContent(color: color), codeStyle: .standard))
            let cgImage = try XCTUnwrap(image.cgImage)
            XCTAssertEqual(
                try rgba(in: cgImage, x: 600, y: 120),
                try rgba(in: cgImage, x: 600, y: 1530),
                "The footer should retain the card color: \(color.hex)"
            )
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let reduced = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 800), format: format).image { _ in
                image.draw(in: CGRect(x: 0, y: 0, width: 600, height: 800))
            }
            try assertDownloadCode(in: XCTUnwrap(reduced.cgImage))
            for quality in [0.9, 0.65] {
                let compressed = try XCTUnwrap(reduced.jpegData(compressionQuality: quality))
                try assertDownloadCode(in: XCTUnwrap(UIImage(data: compressed)?.cgImage))
            }
            let attachment = XCTAttachment(image: image)
            attachment.name = "screenshot-share-color-\(color.id)"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    func testDefaultExportHasTransparentCornersAndACenteredRadialStampAcrossLightAndDarkColors() throws {
        for color in [
            NipponColor.fallback,
            NipponColor(id: "green", name: "", cname: "", hex: "1B504D", foreground: "light", family: "green"),
            NipponColor(id: "pale", name: "", cname: "", hex: "F8C3CD", foreground: "dark", family: "pink"),
            NipponColor(id: "yellow", name: "", cname: "", hex: "FBE251", foreground: "dark", family: "yellow"),
            NipponColor(id: "white", name: "", cname: "", hex: "FFFFFB", foreground: "dark", family: "gray")
        ] {
            let content = makeContent(color: color)
            let image = try XCTUnwrap(ScreenshotShareRenderer.render(content))
            let png = try XCTUnwrap(image.pngData())
            let cgImage = try XCTUnwrap(UIImage(data: png)?.cgImage)
            let background = try rgba(in: cgImage, x: 600, y: 120)
            XCTAssertEqual(cgImage.width, 1200)
            XCTAssertEqual(cgImage.height, 1600)
            XCTAssertEqual(try alpha(in: cgImage, x: 0, y: 0), 0)
            XCTAssertEqual(try alpha(in: cgImage, x: 1199, y: 0), 0)
            XCTAssertEqual(try alpha(in: cgImage, x: 0, y: 1599), 0)
            XCTAssertEqual(try alpha(in: cgImage, x: 1199, y: 1599), 0)
            XCTAssertEqual(try alpha(in: cgImage, x: 600, y: 800), 255)

            var markPixels = 0
            for y in stride(from: 1342, through: 1534, by: 4) {
                for x in stride(from: 504, through: 696, by: 4) {
                    let pixel = try rgba(in: cgImage, x: x, y: y)
                    let distance = hypot(Double(x - 600), Double(y - 1438))
                    if distance > 81 {
                        XCTAssertEqual(pixel, background, "The stamp must have no rectangular backing.")
                    } else if pixel != background {
                        markPixels += 1
                    }
                }
            }
            XCTAssertGreaterThan(markPixels, 100, "The radial code and center logo must render.")
            XCTAssertEqual(
                try rgba(in: cgImage, x: 520, y: 1358), background,
                "The stamp's square corner must retain the card color."
            )
            let attachment = XCTAttachment(image: image)
            attachment.name = "screenshot-share-sunburst-\(color.id)"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    func testScreenshotWhilePreviewIsOpenKeepsOriginalMomentAndTime() throws {
        let controller = ScreenshotShareController()
        controller.prepare(moment: makeContent().moment, capturedAt: Date(timeIntervalSince1970: 100), canPresent: true)
        let original = try XCTUnwrap(controller.preview)

        let changedMoment = makeContent(phrase: .fallback).moment
        controller.prepare(moment: changedMoment, capturedAt: Date(timeIntervalSince1970: 200), canPresent: true)
        XCTAssertEqual(controller.preview?.id, original.id)
        XCTAssertEqual(controller.preview?.content.capturedAt, Date(timeIntervalSince1970: 100))
        XCTAssertEqual(controller.preview?.content.moment, original.content.moment)

        controller.preview = nil
        controller.prepare(moment: makeContent().moment, capturedAt: Date(timeIntervalSince1970: 300), canPresent: true)
        XCTAssertNotEqual(controller.preview?.id, original.id)
        XCTAssertEqual(controller.preview?.content.capturedAt, Date(timeIntervalSince1970: 300))
    }

    func testScreenshotIsIgnoredWhenAppCannotPresent() {
        let controller = ScreenshotShareController()
        controller.prepare(moment: makeContent().moment, capturedAt: .now, canPresent: false)
        XCTAssertNil(controller.preview)
    }

    func testScreenshotCancelsPendingPhraseSwapEvenWhenClosedBeforeAnimationEnds() async throws {
        let session = OracleSessionModel()
        session.refreshOnOpen()
        try await Task.sleep(for: .seconds(OraculoMotion.transitionLock + 0.1))
        let original = session.moment
        session.refreshOnCharge()
        session.beginScreenshotShare()
        session.refreshOnCharge()
        session.refreshOnOpen()
        session.refreshOnResumeFromBackground()
        session.endScreenshotShare()

        try await Task.sleep(for: .seconds(OraculoMotion.transitionLock + 0.1))
        XCTAssertEqual(session.moment, original)
        XCTAssertEqual(session.baseColor, original.nipponColor)
        XCTAssertNil(session.overlayColor)
        XCTAssertEqual(session.phraseFadeOpacity, 1)

        let replaced = expectation(description: "A new charge works after closing the share preview")
        session.refreshOnCharge { replaced.fulfill() }
        await fulfillment(of: [replaced], timeout: OraculoMotion.phraseSwapDelay + 1)
        XCTAssertNotEqual(session.moment, original)
    }

    func testScreenshotNotificationPresentsCardWithoutVisibleShareEntry() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = try XCTUnwrap(scene.windows.first(where: \.isKeyWindow))
        let host = try XCTUnwrap(window.rootViewController)

        try await Task.sleep(for: .milliseconds(500))
        XCTAssertNil(host.presentedViewController)
        NotificationCenter.default.post(name: UIApplication.userDidTakeScreenshotNotification, object: nil)
        try await Task.sleep(for: .milliseconds(500))

        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let attachment = XCTAttachment(image: image)
        attachment.name = "screenshot-share-preview-iphone"
        attachment.lifetime = .keepAlways
        add(attachment)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        try VNImageRequestHandler(cgImage: XCTUnwrap(image.cgImage)).perform([request])
        let text = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy.MM.dd"
        XCTAssertTrue(text.contains(formatter.string(from: .now)), text)
        XCTAssertNil(host.presentedViewController, "The preview should appear over the blurred page without a system sheet.")
        let swipe = try XCTUnwrap((window.gestureRecognizers ?? []).compactMap { $0 as? UISwipeGestureRecognizer }
            .first { $0.numberOfTouchesRequired == 3 && $0.direction == .down })
        XCTAssertFalse(swipe.isEnabled, "System screenshot previews must also suspend the gesture.")

        NotificationCenter.default.post(name: UIApplication.userDidTakeScreenshotNotification, object: nil)
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertNil(host.presentedViewController)
    }

    func testSavingPreservesPNGInPhotoLibrary() async throws {
        guard PHPhotoLibrary.authorizationStatus(for: .addOnly) == .authorized else {
            throw XCTSkip("Requires simulator Photos add-only permission to exercise the save.")
        }
        let image = try XCTUnwrap(ScreenshotShareRenderer.render(makeContent()))
        let data = try XCTUnwrap(image.pngData())
        try await ScreenshotPhotoLibrary.save(data, capturedAt: makeContent().capturedAt)
    }

    private func makeContent(
        phrase: Phrase = Phrase(
            id: "test",
            text: "好事正在路上",
            textEn: "Good things are on their way.",
            layer: "anchor",
            emotionTheme: "light_comfort"
        ),
        color: NipponColor = .fallback
    ) -> ScreenshotShareContent {
        ScreenshotShareContent(
            moment: OracleMoment(phrase: phrase, nipponColor: color, dayKey: "2026-12-02"),
            capturedAt: Date(timeIntervalSince1970: 1_796_198_707),
            timeZone: TimeZone(secondsFromGMT: 8 * 3600)!
        )
    }

    private func findShareGestureView(in view: UIView) -> ThreeFingerShareGestureView? {
        if let gestureView = view as? ThreeFingerShareGestureView { return gestureView }
        return view.subviews.lazy.compactMap { self.findShareGestureView(in: $0) }.first
    }

    private func assertDownloadCode(in image: CGImage) throws {
        let detector = try XCTUnwrap(CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: CIContext(options: [.useSoftwareRenderer: true]),
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        ))
        let codes = detector.features(in: CIImage(cgImage: image)).compactMap { $0 as? CIQRCodeFeature }
        XCTAssertEqual(
            codes.first?.messageString,
            "https://apps.apple.com/app/id6795958533"
        )
    }

    private func alpha(in image: CGImage, x: Int, y: Int) throws -> UInt8 {
        try rgba(in: image, x: x, y: y)[3]
    }

    private func rgba(in image: CGImage, x: Int, y: Int) throws -> [UInt8] {
        let sample = try XCTUnwrap(image.cropping(to: CGRect(x: x, y: y, width: 1, height: 1)))
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try XCTUnwrap(CGContext(
            data: &pixel,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(sample, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return pixel
    }
}

private final class RecognizedShareSwipe: UISwipeGestureRecognizer {
    override var state: UIGestureRecognizer.State {
        get { .recognized }
        set {}
    }
}

private final class ShareGestureTouch: UITouch {
    let point: CGPoint

    init(point: CGPoint) {
        self.point = point
        super.init()
    }

    override func location(in view: UIView?) -> CGPoint {
        point
    }
}
