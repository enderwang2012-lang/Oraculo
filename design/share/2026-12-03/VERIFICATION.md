# Radial Download Code Verification

The approved visual is a 160 px radial stamp on a 1200 x 1600 portrait card.
The date center is y = 1304 px; the stamp center is (600, 1438) px.
The date and English subtitle both use an 11 pt light font on the 300 x 400
logical canvas, with the same secondary text color.
The transparent code mask and spiral logo share the primary text color at
80 percent opacity. The logo diameter is 176 / 600 of the stamp.

## Payload And Assets

- Payload: `https://apps.apple.com/app/id6795958533`
- Cached encoded source: `generator-original.svg`
- Encoding metadata: `generator-metadata.json`
- App template mask: `ios/Oraculo/Assets.xcassets/ShareSunburstCode.imageset/`
- Center logo: `ios/Oraculo/Assets.xcassets/ShareQRCodeMark.imageset/`
- Generator source: `https://github.com/AnglerS888/kuima-generator`
- Generator endpoint used for the fixed source: `https://wx.xbao.fun/api/encode`

Only the public download URL was sent to the generator. The logo was composited
locally. Rendering and saving in the iOS app use bundled assets and no network
requests. No generator or decoder implementation was copied into the app.

## Decoder Evidence

Run `node output/screenshot-share-2026-12-03/verify-sunburst-download.cjs` from
the repository root to reproduce the format-specific checks. This sends only
the generated sample cards to `https://wx.xbao.fun/api/decode`.

The machine-readable results are in `download-decoder-results.json`.

| Sample | Direct decode | With preprocessing |
| --- | --- | --- |
| Pink, pale, yellow, white: 160 px stamp | 4 / 4 | Not needed |
| Pink, pale, yellow, white: full 1200 x 1600 PNG | 4 / 4 | Not needed |
| Green: 160 px stamp and full PNG | 0 / 2 | 2 / 2 after pixel inversion |
| All five colors: 600 px wide JPEG at quality 65 | 0 / 5 | Green inversion also failed |
| Pink: 450 px and 375 px wide PNG | 0 / 2 | Not tested |

All successful samples returned the exact payload with zero corrections.
The decoder looks for dark locator patterns on light backgrounds. Green's
successful inversion demonstrates intact encoded data, not direct scanner
compatibility. Small locator patterns also fall below that decoder's size
filter, so its failures do not establish the behavior of another scanner.

macOS Vision with the standard `.qr` symbology returned no payload for the
original black-and-white code, both 600 px colored samples, and both 160 px
colored samples. Results: `apple-vision-results.json`.

The native iOS renderer exports are `native-pink-card.png` and
`native-green-card.png`. Repeating the checks on those files produced the same
polarity and compression outcomes; see `native-download-decoder-results.json`.
The combined artwork is `native-card-preview.png`, and the captured simulator
screen is `native-iphone-preview.png`.

## Integration Status

Normal screenshot capture now uses the centered radial code in Debug and
Release. The screenshot preview, Photos saving, and close behavior remain
the same. Both debug launch arguments, `--preview-screenshot-share` and
`--preview-sunburst-share`, open that normal share preview.

On December 3, 2026, the user reported that WeChat camera scanning and image
recognition both work on the supplied image, and Apple Camera cannot recognize
it. This is a user-reported scanner check, not an agent-observed device test.
The exact tested palette, WeChat version, device, destination-page navigation,
and results after messaging compression were not separately confirmed.

The existing standard QR renderer remains an internal alternative with its
own native QR-decoder tests. Those tests are not evidence of radial-code
compatibility. There is no visible code-style selector or share entry point.

## Transparent Corners

The supplied `native-pink-card.png` is a 1200 x 1600 RGBA PNG. Inspection found
alpha = 0 at all four corner pixels. The edge midpoint and center use the
opaque card color RGB(219, 77, 109). No white corner backing is encoded.

The user reported white outside the rounded corners after sending the image
in WeChat. Without the received file, it is not possible to distinguish a
white display background from flattening during saving or transmission.

`pink-wechat-solid.png` is a comparison image with transparent and antialiased
corner pixels composited over the same pink. It has no alpha channel and its
outer boundary is rectangular. All originally opaque pixels, including the
code and wording, are unchanged. Normal app exports retain transparent,
rounded corners pending the user's comparison result.

## Normal Screenshot Integration Verification

On December 3, 2026, the normal controller and renderer defaults were switched
to the approved radial asset. Before the subsequent timestamp size adjustment,
the default-export pink and green cards were compared against the previously
supplied native PNGs after decoding to RGBA. Both comparisons were
pixel-identical. The mask asset bytes were unchanged.

The new controller regression test first failed against the old square-code
default, then passed after the default was changed. The full hosted suite
passed all 11 tests with no skipped tests, including the default radial
geometry across five palettes, PNG corner transparency after serialization,
frozen screenshot content, Photos saving, and screenshot notifications.

The first UI run had one failing test: the first launch did not present the
preview, and its accessibility hierarchy contained the original main page.
Automation setup paused for approximately 60 seconds during that launch.
The other two UI tests passed. The entire three-test UI suite was rerun with
no application or test changes and passed with no skipped tests. The cause
of the initial launch failure has not been established.

- Hosted results and initial UI failure:
  `/tmp/oraculo-share-default-radial-20261203.xcresult`
- Initial run log:
  `/tmp/oraculo-share-default-radial-20261203.log`
- Passing UI rerun:
  `/tmp/oraculo-share-default-radial-ui-retry-20261203.xcresult`
- UI rerun log:
  `/tmp/oraculo-share-default-radial-ui-retry-20261203.log`
- Exported first-run attachments: `normal-first-pass/`
- Exported passing UI attachments: `normal-ui-pass/`
- Release simulator build: passed, log
  `/tmp/oraculo-share-default-radial-release-20261203.log`

The opaque pink comparison changes 3749 transparent or antialiased corner
pixels and zero originally opaque pixels. Its dimensions remain
1200 x 1600. It is not the normal app export.

## Timestamp Size Adjustment

The timestamp was increased from 8.5 pt to 11 pt, matching the English
subtitle's font size, light weight, and secondary text color. Its center and
the radial code's geometry remain unchanged.

The focused follow-up passed both hosted tests (five-palette radial rendering
with PNG transparency, plus bilingual text and frozen-time OCR) and the UI
preview layout and close test, with no skipped tests. The Release simulator
build also passed.

- Results: `/tmp/oraculo-share-date-font-11-20261203.xcresult`
- Test log: `/tmp/oraculo-share-date-font-11-20261203.log`
- Release log: `/tmp/oraculo-share-date-font-11-release-20261203.log`
- Exported attachments: `date-font-11-pass/`
- Updated pink export: `native-pink-card-date-11.png`
- Updated green export: `native-green-card-date-11.png`
- Updated simulator preview: `native-iphone-preview-date-11.png`
- Updated opaque comparison: `pink-wechat-solid-date-11.png`

The updated pink card differs from the original in 5346 pixels, all within
x = 400...799 and y = 1263...1295 (the timestamp region). The stamp region
is pixel-identical. The original supplied files remain available for comparison.
The updated opaque comparison changes zero originally opaque pixels.

## Footer Position Adjustment

The date and radial stamp were moved down together by 6 logical points
(24 export pixels). Their separation, typography, colors, and stamp size
are unchanged. The stamp's layout bounds end at y = 1518 px, leaving
82 px before the card's bottom edge.

All three focused hosted tests and the preview layout and close UI test
passed with no skipped tests. The Release simulator build also passed.
Pink and green RGBA comparisons confirmed an exact 24 px translation of
the footer and no changes outside it. The corners remain transparent.

- Results: `/tmp/oraculo-share-footer-lower-6-20261203.xcresult`
- Test log: `/tmp/oraculo-share-footer-lower-6-20261203.log`
- Release log: `/tmp/oraculo-share-footer-lower-6-release-20261203.log`
- Exported attachments: `footer-lower-6-pass/`
- Pink export: `native-pink-card-footer-lower.png`
- Green export: `native-green-card-footer-lower.png`
- Simulator preview: `native-iphone-preview-footer-lower.png`

## Previous Local App Verification

On December 3, 2026, the iPhone 17 Pro simulator run passed all 10
`OraculoShareTests` and all 3 `ScreenshotShareUITests`, with no skipped tests.
This includes native radial rendering without a backing rectangle, standard
QR recognition across five palettes and reduced/compressed images, Photos
saving, screenshot time preservation, and returning to the original page.

- Result bundle: `/tmp/oraculo-share-sunburst-regression-20261203.xcresult`
- Test log: `/tmp/oraculo-share-sunburst-regression-20261203.log`
- Release simulator build: passed, log `/tmp/oraculo-share-sunburst-release-20261203.log`

These checks establish rendering and app behavior. They do not establish
the radial code's compatibility with a third-party phone scanner.
