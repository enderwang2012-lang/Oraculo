# Oraculo 1.2.0 (10)

## Build 10 Privacy Correction

The Account Holder requested fixing the Guideline 5.1.1(iv) issue and
resubmitting the same 1.2.0 release on 2026-12-04.

- Removed the dismissible custom explanation before the system location prompt.
- Tapping the location control with undetermined authorization now opens the
  iOS permission request directly. The purpose string explains weather and
  elevation use.
- Declining the system request returns to the main page without an additional
  Settings prompt. A later user-initiated tap still offers the Settings link.
- Location remains optional and disabled by default; disabling clears caches.
- App and Widget both use marketing version 1.2.0 and build 10.
- Brand assets, share-card composition, gestures, and corpus/calendar v16 remain
  part of this release.
- English and Chinese reviewer instructions describe the correction.

### Build 10 Customer Release Notes

Feature-focused wording confirmed by the Account Holder on 2026-12-04:

更新 App 图标与小组件标志
三指下滑或截屏，生成中英文短句卡片并保存到相册
优化分享卡片动画与锁屏小组件排版

### Build 10 Verification And Submission

- Regression test first reproduced the rejected flow on build 9: tapping the
  location control did not directly present the system permission request.
- After the correction, both fresh permission paths passed: allow and disable,
  and deny followed by a later optional Settings prompt.
- Swift Package core tests: 46 passed, zero failures.
- Full iOS Simulator suite: 23 passed, zero failures, zero skips, including
  15 hosted share tests and 8 UI tests.
- Result bundle: `/tmp/oraculo-build10-regression.xcresult`.
- Release readiness, App Store asset validation, and all 22 brand images passed.
- Release archive: `outputs/releases/Oraculo-1.2.0-10.xcarchive`.
- Archive succeeded; deep strict code-signature verification passed.
- Archived App and Widget both contain 1.2.0 (10). The App's system location
  purpose string describes local weather and elevation use.
- All 27 compiled App asset records match build 9, apart from the catalog
  compilation timestamp; the Widget asset catalog is byte-identical.
- Upload succeeded on 2026-12-04 at 17:59:07 (Asia/Shanghai), with
  `EXPORT SUCCEEDED`. The same future April 2027 SDK warning was returned.
- Processed build ID: `ac34b6d1-67cf-4b38-b71b-9fdee41180e2`.
- Replaced build 9 with build 10 and saved the corrected reviewer instructions.
  The customer release notes retain only the three approved feature lines.
- Resubmitted the existing submission at 18:05 (Asia/Shanghai).
- Submission ID: `ddcf413a-d2c7-4423-a8b3-0f888e64f4b0`.
- Submission detail explicitly shows 1.2.0 (10) and Waiting for Review.
- Review URL: `https://appstoreconnect.apple.com/apps/6795958533/distribution/reviewsubmissions/details/ddcf413a-d2c7-4423-a8b3-0f888e64f4b0`.
- Automatic release after approval, immediate rollout, and preserved ratings
  remain selected.
- The internal TestFlight group "测试" contains 1.2.0 (10), shown as Testing
  with 90 days remaining. Device installation of build 10 is not yet verified.
- The separate approved "宣传" custom product page was not changed.
- App approval and public availability of 1.2.0 remain pending.

## Build 9 Replacement

The Account Holder requested replacing build 8 in the same 1.2.0 release on
2026-12-04 to include the three-finger share gesture and card entrance animation.
The original App submission was cancelled after it entered In Review; the version
returned to Developer Rejected. The separate "宣传" product-page submission was
not cancelled and was observed In Review.

- App and Widget both use marketing version 1.2.0 and build 9.
- Three-finger downward swipe opens the existing share-card flow without taking
  a system screenshot or writing to Photos. The screenshot trigger remains available.
- The preview card fades, moves upward, and scales from 90 percent with a gentle
  spring. Save and close controls appear in sequence.
- Reduce Motion uses a brief fade; VoiceOver has a custom share-card action.
- Photos Add Only permission is requested only when saving; its explanation now
  describes cards generated with either trigger.
- The new A logo assets, approved share-card composition, and corpus/calendar v16
  are retained. Compiled App and Widget asset catalogs match build 8 byte for byte.
- English/Chinese reviewer instructions and customer release notes include the
  three-finger gesture.

### Current Customer Release Notes

更新 App 图标与小组件标志
三指下滑或截屏，生成中英文短句卡片并保存到相册
优化分享卡片动画与锁屏小组件排版

### Build 9 Verification

- Full iOS Simulator regression: 15 hosted share tests and 6 UI tests passed,
  zero failures. Photos Add Only permission was reset before the run; the UI
  test accepted the first-use system prompt and verified the Saved state.
- Fixed the UI test's interruption handling so it also handles system-owned
  permission dialogs and excludes the Don't Allow button.
- Result bundle: `/tmp/oraculo-build9-regression-2.xcresult`.
- Archive: `outputs/releases/Oraculo-1.2.0-9.xcarchive`.
- Release archive succeeded; deep strict code-signature verification passed.
- App and Widget build numbers, version, A logo asset catalogs, Photos purpose
  string, and unchanged resource hashes were checked in the archive.
- App Store asset validation and whitespace checks passed.
- App Store Connect upload succeeded on 2026-12-04 at 13:28:06
  (Asia/Shanghai), with `EXPORT SUCCEEDED`; server-side processing followed.
- Real iPhone three-finger touch recognition remains a device acceptance check;
  automation covers recognizer installation, lifecycle, filtering, callback flow,
  and single-finger behavior.

### Build 9 Submission Evidence

Verified in App Store Connect on 2026-12-04:

- Implementation commit: `5dbfa76fc0e8ee9948a7b9a019e8d9ec592d8762`,
  pushed to GitHub `main` and verified against the remote ref.
- Processed build ID: `4301f158-fa53-4f3e-82c0-ecea33bce719`.
- Build metadata: binary Validated, version 1.2.0, build 9, bundle `ai.oraculo.app`,
  upload time 13:28 (Asia/Shanghai).
- New App submission ID: `ddcf413a-d2c7-4423-a8b3-0f888e64f4b0`.
- Submitted at 13:35 (Asia/Shanghai); submission detail shows Waiting for Review
  and explicitly lists 1.2.0 (9).
- Review URL: `https://appstoreconnect.apple.com/apps/6795958533/distribution/reviewsubmissions/details/ddcf413a-d2c7-4423-a8b3-0f888e64f4b0`.
- Automatic release after approval, immediate rollout, and preserved ratings
  were verified before submitting.
- The existing internal TestFlight group "测试" contains 1.2.0 (9), shown as
  Testing with 90 days remaining. Updated testing instructions were saved and
  read back from a fresh page.
- The separate "宣传" submission `ac68be83-fa77-4e53-b062-4b7676961dae`
  completed review and its custom product page item is Approved.
- App approval and public availability of 1.2.0 remain pending.

## Original Build 8 Record

The following records describe the original build and its first submission.

## Repository

- Implementation commit: `cc601d496ffa649ac706441e09e0359124d610d9`.
- Branch: `main`, pushed to `https://github.com/enderwang2012-lang/Oraculo`.
- All existing local branch tips are ancestors of `main`; there were no additional branch commits to merge.
- Unrelated corpus drafts, unused historical payloads, and private filing correspondence remain local and are not part of this release.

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
- App Store Connect processed build ID: `6f23a5ff-d652-4485-86da-f9d14f439cf2`.
- The processed build's icon preview shows the new A logo.
- The default 1.2.0 product page and the updated custom product page both contain the new header, search artwork, and four screenshots.

Resource SHA-256 values:

```text
phrases: 8c02adee65005c1d7a0f280d1ede0599bb30da1bfd40a789df30d93954fa1a30
calendar: 7c45a4f6d143515751e9c1f467e1c7ba8a769ddfff7004c2049a65760f6f9a7f
bundled metadata: 68ef30664500d5b428cf7b706e115a431c170915fa3f02ca6a209d0c1ca27677
```

## Promotional Product Page

- Existing custom product page: 宣传.
- Previously approved App Store Connect record: `d410fed3-0963-4a8a-b221-ae51fd0e34ac`.
- Updated App Store Connect record: `4974f5ca-3651-46ed-ba7d-2fd909e5b2ea`.
- Public page ID: `3819f393-8803-493e-8312-52a9fcc28555`.
- Public URL: `https://apps.apple.com/us/app/oraculo/id6795958533?ppid=3819f393-8803-493e-8312-52a9fcc28555`.
- The previously approved page's public link was enabled before creating the update.
- Preserved the approved composition and promotional copy; uploaded the six refreshed images.
- Preserved all ten selected keywords: 每日一句, 日签, 小组件, 锁屏组件, 色彩, 短句, 桌面组件, 心情, 诗意, 每日.
- Updated page submitted on 2026-12-04 at 12:13 (Asia/Shanghai); App Store Connect shows Waiting for Review.
- Apple publishes approved edits automatically at the existing URL, replacing the previous approved page. Reference: `https://developer.apple.com/help/app-store-connect/create-custom-product-pages/configure-multiple-product-page-versions`.

## Submission Configuration

- Version 1.2.0, build 8, bundle ID `ai.oraculo.app`.
- Automatic release after App Review approval, available to all users immediately.
- Preserve existing App Store ratings.
- English review notes: `review-notes-1.2.0.en.md`.
- Export options: `AppStoreExportOptions.plist`.

## Review Submission Evidence

Both submissions were verified in their App Review detail pages on 2026-12-04:

| Item | Submitted At (Asia/Shanghai) | Submission ID | Observed Status |
| --- | --- | --- | --- |
| iOS App 1.2.0 (8) | 2026-12-04 12:13 | `ed894536-20f5-4c59-971c-686daa76ca2e` | Waiting for Review |
| 宣传 custom product page | 2026-12-04 12:13 | `ac68be83-fa77-4e53-b062-4b7676961dae` | Waiting for Review |

- App review: `https://appstoreconnect.apple.com/apps/6795958533/distribution/reviewsubmissions/details/ed894536-20f5-4c59-971c-686daa76ca2e`.
- Product page review: `https://appstoreconnect.apple.com/apps/6795958533/distribution/reviewsubmissions/details/ac68be83-fa77-4e53-b062-4b7676961dae`.
- The product page submission is associated with the existing approved iOS 1.1.0 version and is reviewed separately from the App 1.2.0 submission.
- Submission is confirmed; Apple approval and public availability of these updates are still pending.

## Website And Corpus Read-Back

Verified the production host `https://oraculo-corpus.vercel.app` after the implementation push:

- Home, privacy, support, and App icon downloads match repository files byte for byte.
- Corpus CDN verifier passed: release v16, 261 phrases, matching phrase and calendar SHA-256 values.
- No new corpus publication was needed.

| Production Path | SHA-256 |
| --- | --- |
| `/` | `74b223d7cbf0aec9a2226ef2e40217e21af1e00e99325dfec4213b415d622646` |
| `/privacy/` | `1ac375378577aea5e0356ed5444ee895a8482da19166595adfc7028c4bc26ca0` |
| `/support/` | `364c14c73e530bb59789ad0383e2931e082ec869a6628442f19bdc3e9b4c0700` |
| `/assets/app-icon.png` | `4b5a0f27d86598246827803dfc1d9b4ccd2828e8e77b65ab3bf9117ef452994d` |
