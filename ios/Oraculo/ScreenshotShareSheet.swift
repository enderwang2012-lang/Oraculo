import Photos
import SwiftUI
import UniformTypeIdentifiers

struct ScreenshotShareSheet: View {
    let preview: ScreenshotSharePreview
    let onClose: () -> Void
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false
    @State private var isSaving = false
    @State private var hasSaved = false
    @State private var saveIssue: ScreenshotSaveIssue?

    private var color: NipponColor { preview.content.moment.nipponColor }

    var body: some View {
        GeometryReader { geometry in
            let cardWidth = max(1, min(geometry.size.width - 64, (geometry.size.height - 208) * 0.75, 390))
            let freeHeight = geometry.size.height - cardWidth * 4 / 3 - 150
            let topSpace = min(max(20, freeHeight * 0.72), max(20, freeHeight - 24))
            VStack(spacing: 0) {
                Spacer()
                    .frame(height: topSpace)

                VStack(spacing: 30) {
                    Image(uiImage: preview.image)
                        .resizable()
                        .aspectRatio(3 / 4, contentMode: .fit)
                        .frame(width: cardWidth)
                        .shadow(color: .black.opacity(0.12), radius: 24, x: 0, y: 12)
                        .scaleEffect(hasAppeared || reduceMotion ? 1 : 0.9)
                        .offset(y: hasAppeared || reduceMotion ? 0 : 24)
                        .opacity(hasAppeared ? 1 : 0)
                        .animation(
                            reduceMotion ? .easeOut(duration: 0.16) : OraculoMotion.shareCardEntrance,
                            value: hasAppeared
                        )
                        .accessibilityLabel(
                            "\(preview.content.moment.phrase.text)，\(preview.content.moment.phrase.textEn)，\(preview.content.timestampText)"
                        )
                        .accessibilityIdentifier("screenshot-share-card")
                        .accessibilityAddTraits(.isImage)

                    Button {
                        Task { await saveImage() }
                    } label: {
                        Group {
                            if isSaving {
                                ProgressView()
                                    .tint(color.primaryTextColor)
                            } else {
                                Image(systemName: hasSaved ? "checkmark" : "arrow.down.to.line")
                                    .font(.system(size: 23, weight: .light))
                            }
                        }
                        .frame(width: 56, height: 56)
                        .background(color.primaryTextColor.opacity(0.07), in: Circle())
                        .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(color.primaryTextColor)
                    .opacity(hasAppeared ? (hasSaved ? 0.55 : 0.9) : 0)
                    .offset(y: hasAppeared || reduceMotion ? 0 : 10)
                    .animation(
                        .easeOut(duration: reduceMotion ? 0.16 : 0.22)
                            .delay(reduceMotion ? 0 : 0.12),
                        value: hasAppeared
                    )
                    .disabled(isSaving || hasSaved)
                    .accessibilityLabel(hasSaved ? "已保存" : "保存图片")
                    .accessibilityIdentifier("save-screenshot-share-card")
                    .help("保存图片")
                }

                Spacer(minLength: 24)

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 21, weight: .ultraLight))
                        .frame(width: 48, height: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(color.primaryTextColor.opacity(0.55))
                .opacity(hasAppeared ? 1 : 0)
                .animation(
                    .easeOut(duration: reduceMotion ? 0.16 : 0.22)
                        .delay(reduceMotion ? 0 : 0.18),
                    value: hasAppeared
                )
                .disabled(isSaving)
                .accessibilityLabel("关闭")
                .accessibilityIdentifier("close-screenshot-share-card")
                .help("关闭")
                .padding(.bottom, 16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background {
            color.swiftUIColor.opacity(0.24)
                .overlay(.black.opacity(0.06))
                .ignoresSafeArea()
        }
        .onAppear {
            hasAppeared = true
        }
        .sensoryFeedback(.success, trigger: hasSaved)
        .accessibilityAction(.escape) {
            guard !isSaving else { return }
            onClose()
        }
        .alert(item: $saveIssue) { issue in
            if issue == .denied {
                return Alert(
                    title: Text("无法保存图片"),
                    message: Text("请在系统设置中允许 Oraculo 向相册添加照片。"),
                    primaryButton: .default(Text("前往设置")) {
                        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                        openURL(url)
                    },
                    secondaryButton: .cancel(Text("取消"))
                )
            }
            return Alert(
                title: Text("无法保存图片"),
                message: Text(issue == .restricted ? "当前设备限制了向相册添加照片。" : "图片未能保存，请稍后重试。"),
                dismissButton: .default(Text("知道了"))
            )
        }
    }

    @MainActor
    private func saveImage() async {
        guard !isSaving, !hasSaved else { return }
        isSaving = true
        defer { isSaving = false }

        do {
            try await ScreenshotPhotoLibrary.save(preview.pngData, capturedAt: preview.content.capturedAt)
            hasSaved = true
        } catch let issue as ScreenshotSaveIssue {
            saveIssue = issue
        } catch {
            saveIssue = .writeFailed
        }
    }
}

private enum ScreenshotSaveIssue: String, Error, Identifiable {
    case denied
    case restricted
    case writeFailed

    var id: String { rawValue }
}

enum ScreenshotPhotoLibrary {
    static func save(_ pngData: Data, capturedAt: Date) async throws {
        var status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if status == .notDetermined {
            status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        }
        guard status == .authorized || status == .limited else {
            throw status == .restricted ? ScreenshotSaveIssue.restricted : ScreenshotSaveIssue.denied
        }

        try await PHPhotoLibrary.shared().performChanges {
            let request = PHAssetCreationRequest.forAsset()
            let options = PHAssetResourceCreationOptions()
            options.uniformTypeIdentifier = UTType.png.identifier
            options.originalFilename = "Oraculo-\(Int(capturedAt.timeIntervalSince1970)).png"
            request.addResource(with: .photo, data: pngData, options: options)
        }
    }
}
