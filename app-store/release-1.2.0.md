# Oraculo 1.2.0 (8)

## Release Scope

- Replace the App icon, Widget marks, website icon, and share-card center mark with the approved A logo.
- Preserve the original layered main-screen long-press mark.
- Present a bilingual portrait card after a system screenshot, with the frozen screenshot time.
- Save a 1200 x 1600 PNG with transparent rounded corners using Photos Add Only permission.
- Preserve the approved circular download stamp; WeChat recognizes it, Apple Camera does not.
- Refine Lock Screen inline widget alignment with the system Label layout.
- Bundle corpus/calendar release v16 with 261 reviewed bilingual phrases.

## Customer Release Notes

更新 App 图标与小组件标志
截屏后可生成中英文短句卡片，保存到相册
优化锁屏小组件的排版

## Verification On 2026-12-04

- Python: 52 tests passed.
- Swift package: 46 tests passed.
- iOS Simulator: 11 hosted share tests and 5 UI tests passed with no skips.
- Brand asset validation: 22 images passed; original ChargeMark preserved.
- Independent read-only code review found no blocking issues.
- Release archive succeeded and code signature verification passed.
- App and Widget contain 1.2.0 (8), corpus/calendar v16, and identical bundled resource hashes.
- Compiled assets include the three new App icon appearances, ShareQRCodeMark, ShareSunburstCode, and the preserved ChargeMark.
- App Store Connect upload succeeded at 11:45:58 China time; export completed successfully. Apple accepted the iOS 26.5 SDK, with a future SDK requirement warning for April 2027.
- Fresh Lock Screen, Home Screen, and App captures use 1.2.0 (8). The unchanged StandBy view retains the approved December 2 capture.
- App Store submission evidence will be recorded after completion.

Resource SHA-256 values:

```text
phrases: 8c02adee65005c1d7a0f280d1ede0599bb30da1bfd40a789df30d93954fa1a30
calendar: 7c45a4f6d143515751e9c1f467e1c7ba8a769ddfff7004c2049a65760f6f9a7f
bundled metadata: 68ef30664500d5b428cf7b706e115a431c170915fa3f02ca6a209d0c1ca27677
```

## Promotional Product Page

- Existing custom product page: 宣传.
- App Store Connect record: `d410fed3-0963-4a8a-b221-ae51fd0e34ac`.
- Public page ID: `3819f393-8803-493e-8312-52a9fcc28555`.
- Observed on December 4: approved, public link enabled, Publish button disabled.
- Preserve the approved composition while updating affected captures for the new brand.

## Submission Configuration

- Version 1.2.0, build 8, bundle ID `ai.oraculo.app`.
- Automatic release after App Review approval, available to all users immediately.
- Preserve existing App Store ratings.
- English review notes: `review-notes-1.2.0.en.md`.
- Export options: `AppStoreExportOptions.plist`.
