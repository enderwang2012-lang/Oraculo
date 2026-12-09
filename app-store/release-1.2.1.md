# Oraculo 1.2.1 (11)

## Release Scope

- Ship the Account Holder's approved local weather-context, phrase-variety,
  and future-widget scheduling changes.
- On 2026-12-09, the Account Holder reconfirmed that all corpus additions
  were reviewed and approved. No phrase text or dispatch tags were changed
  during this release preparation.
- Bundle the already published corpus/calendar v18: 323 reviewed bilingual
  phrases, including the 62 approved winter additions.
- Keep location optional and disabled by default. Preserve the corrected
  direct iOS system permission request from 1.2.0 (10).
- Preserve the approved brand assets, three-finger/screenshot card flow,
  existing product-page artwork, free pricing, and availability settings.
- Do not include private filing correspondence, old review drafts, or unused
  historical corpus payloads in this release commit.

## Customer Release Notes

加入 62 条冬季短句
开启位置情境后，雨雪、雾天和大风时可自动换上应景短句
减少短句重复，优化小组件每日内容更新

## Baseline

- On 2026-12-09, App Store Connect shows 1.2.0 (10) as Ready for Distribution.
- App and Widget version source: `ios/project.yml`, 1.2.1 (11).
- Reviewer instructions: `review-notes-1.2.1.en.md` and
  `review-notes.zh-Hans.md`.
- Existing customer description, keywords, artwork, support URL, privacy
  policy, and account-bound review contact details are retained.
- The November review CSV is a historical snapshot; regression checks now
  distinguish it from the December winter additions without changing
  approved corpus text or tags.

## Verification On 2026-12-09

- Python: 53 tests passed.
- Swift Package core: 57 tests passed.
- Final iPhone 17 Pro / iOS 26.5 Simulator suite: 25 tests passed, zero
  failures and zero skips, including 17 hosted tests and 8 UI tests.
- Result bundle: `outputs/releases/Oraculo-1.2.1-11-final-tests.xcresult`.
- The first Simulator run had one launch-time failure in the resume UI test.
  It passed on isolated rerun and in the subsequent complete final suite.
- Added hosted regression tests first reproduced exhausted weather pools
  forcing repeats and screenshot interruption consuming the daily weather
  swap before display. Both pass after the corrections.
- Weather swaps now preserve the current phrase when all matching candidates
  are suppressed, and only mark the day after actual phrase replacement.
- Widget snapshot reuse reserves the real phrase's semantic/cadence metadata
  rather than placeholders, matching freshly generated entries.
- Release readiness, App Store assets, corpus source, dispatch, freshness,
  adaptive text colors, and Lock Screen inline checks passed.
- All 22 brand images passed validation. No brand asset was changed.
- Final archive: `outputs/releases/Oraculo-1.2.1-11-final.xcarchive`.
- Release archive succeeded; deep strict code-signature verification passed.
- Archived App and Widget both contain 1.2.1 (11).
- Production corpus read-back matches the unchanged bundled v18 release:
  323 phrases with matching phrase/calendar SHA-256 values.
- Public privacy/support copy now describes the direct system permission
  request and the optional weather-forecast cache accurately.

## Resource SHA-256

```text
phrases: c16c637ced22afeda8a64a9ccd20a5b189f0b3708d3fc9b791cd494d719e301e
calendar: c9d0b796c173ebb0d815f9f66c917344ce2b78d515329e1583eee53321eaa210
```

## App Store Connect

- Implementation commit: `d06cba679598ecd7d77588c1cc83a5f25e83c25f`,
  pushed to GitHub `main` and verified against the remote ref.
- The scoped follow-up read-only review found no remaining blocking issue.
  Direct Widget provider-level reservation tests and physical-device
  acceptance remain residual coverage gaps.
- Upload succeeded on 2026-12-09 at 14:57:00 (Asia/Shanghai), with
  `EXPORT SUCCEEDED`. Processing completed, and build 11 was available
  for selection and attached to store version 1.2.1.
- Build ID: `f4c247a7-0868-44fa-843b-a2de7dc327c5`.
- Apple accepted the iOS 26.5 SDK and returned a future requirement warning:
  starting April 2027, new submissions must use the iOS 27 SDK or later.
- GitHub Production deployment `8402132989` for the implementation commit
  completed successfully at 14:56 (Asia/Shanghai), publishing the privacy
  and support page corrections. After browser control was restored, both
  production pages were read back in Chrome and confirmed to describe the
  direct system location request, optional forecast cache, and local card
  generation accurately.
- The Account Holder confirmed the customer release notes and automatic
  release after approval before the new store version was created.
- Saved the Chinese customer release notes above and the English reviewer
  instructions from `review-notes-1.2.1.en.md`. Other inherited store
  metadata, contact details, artwork, and ratings were not changed.
- Verified automatic release after approval, immediate release to all users
  without phased rollout, and retention of existing ratings.
- Submitted on 2026-12-09 at 15:18 (Asia/Shanghai). The submission detail
  page shows iOS App 1.2.1, build 1.2.1 (11), and Waiting for Review.
- Submission ID: `26a957aa-3e78-4a15-86f5-df76a13b303f`.
- Submission detail:
  `https://appstoreconnect.apple.com/apps/6795958533/distribution/reviewsubmissions/details/26a957aa-3e78-4a15-86f5-df76a13b303f`.
- No App Review approval or public availability of 1.2.1 is implied.
