# Oraculo App Store Package

This directory contains repository-owned submission material for Oraculo.
The release candidate is 1.2.1 (11), with corpus/calendar release v18 and
323 reviewed bilingual phrases. On 2026-12-09, App Store Connect shows
1.2.0 (10) as Ready for Distribution.
Build 1.2.1 (11) uploaded successfully at 14:57 (Asia/Shanghai), completed
processing, and was submitted on 2026-12-09 at 15:18 (Asia/Shanghai).
App Store Connect shows Waiting for Review. The Account Holder confirmed
the customer release notes and automatic release after approval; the update
will be released to all users without phased release and retain existing ratings.
Submission ID: `26a957aa-3e78-4a15-86f5-df76a13b303f`.
This is a review submission, not evidence of approval or public availability.
See `release-1.2.1.md` for the new release's scope and verification evidence.

## Previous Release

App 1.2.0 (8) was submitted on 2026-12-04 at 12:13 (Asia/Shanghai), then withdrawn to include the three-finger share gesture and card entrance animation in build 9.
App 1.2.0 (9) was submitted at 13:35 and shows Waiting for Review. It is also available in the existing internal TestFlight group.
The updated custom product page "宣传" was submitted separately at 12:13 and has been approved; its review was independent of the App build replacement.
The App is configured for automatic release after approval. Approved custom product page edits replace the previous page at its existing URL automatically.
The historical App Store Connect record below is not proof of the current online version.
On 2026-10-10, 1.1.0 (7) was uploaded and submitted for review; the UI showed "waiting for review".
See `release-1.1.0.md` for verification and submission identifiers.
See `release-1.2.0.md` for the previous release's build and submission evidence.

## Ready In Repository

- Simplified Chinese metadata: `metadata/zh-Hans.json`
- Reviewer instructions: `review-notes.zh-Hans.md`
- Previous English reviewer instructions: `review-notes-1.2.0.en.md`
- Current English reviewer instructions: `review-notes-1.2.1.en.md`
- Current promotional sources and exports: `promotional/2026-12-02/`
- Privacy questionnaire recommendation: `APP_PRIVACY_ANSWERS.md`
- Screenshot capture matrix: `screenshots/README.md`
- Content rights evidence and the Account Holder's completed decision record: `CONTENT_RIGHTS_REVIEW.md`
- Deployable privacy and support pages: `../public/privacy/` and `../public/support/`

Validate the package with:

```bash
python3 scripts/validate_app_store_assets.py
```

## App Identity

- Primary locale: Simplified Chinese (`zh-Hans`)
- Bundle ID: `ai.oraculo.app`
- SKU: `oraculo-ios-001`
- Current release candidate version: `1.2.1`
- Current release candidate build: `11`
- Price: Free
- Primary category: Lifestyle
- Secondary category: Utilities
- Support URL: `https://oraculo-corpus.vercel.app/support/`
- Privacy Policy URL: `https://oraculo-corpus.vercel.app/privacy/`
- Marketing URL: `https://oraculo-corpus.vercel.app/`

On 2026-12-04, the deployed home, privacy, support, and App icon files were read back over HTTPS and matched this release's repository files byte for byte.

## Account-Bound Fields

The Account Holder must supply or confirm:

- Developer membership and App Store Connect access
- Seller/copyright name exactly matching the legal account
- App name availability in App Store Connect
- Agreements, tax/banking status if later required, and team roles
- Mainland China filing information if that storefront is selected
- Current age-rating questionnaire
- Export-compliance answer shown for the uploaded build
- Final App Privacy attestation and any future Content Rights changes
- Availability territories and release timing

## Upload Boundary

The 1.0.0 content-rights gate is recorded as resolved. Before any future upload, reopen it if the corpus or provenance changes, verify the public URLs, use final screenshots, and pass Xcode Archive validation.
