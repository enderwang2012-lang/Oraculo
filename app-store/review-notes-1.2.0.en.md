ORACULO 1.2.0 (10)

Guideline 5.1.1(iv) correction from the review of build 9:
The custom location pre-permission dialog has been removed. On a fresh
installation, tapping the location control now opens the iOS system location
permission request directly. There is no custom Continue, Not Now, or close
button before that request. The system alert explains the use of location.
Declining permission returns to the main screen without a Settings prompt.
Only tapping the location control again after a denial offers a Settings link.

This update introduces a new app icon and widget marks, refines Lock Screen
widget layout, and adds an animated phrase card that can be saved to Photos.

No account, registration, login, credentials, or sample files are required.

1. Launch the app to see a phrase, color, and clock.
2. Press and hold the layered mark at the bottom to change the phrase and color.
3. Swipe downward with three fingers on the main screen to open a portrait
   card with the current Chinese and English phrase and timestamp. Opening
   the card this way does not take a system screenshot or save an image.
   A normal iOS screenshot also opens the same card after leaving the system
   screenshot editor. The card enters with a gentle spring animation;
   Reduce Motion uses a brief fade instead.
4. Tap the download icon below the card to save a PNG to Photos. The app asks
   only for permission to add photos. It does not read the photo library.
   Denying this permission does not prevent viewing or closing the card.
5. Tap the close icon at the bottom to return to the original phrase.
6. Add Oraculo from the standard iOS Home Screen or Lock Screen widget gallery.
7. Location context is optional and disabled by default. Tap the location
   icon in the upper-right corner to request permission directly from iOS.
   Denying location permission does not prevent use of phrases, screenshot
   cards, or widgets. After allowing access, tap the location icon again to
   disable the feature and clear its local caches.

With VoiceOver enabled, use the phrase's "生成分享卡" custom action to open
the same card instead of the three-finger gesture.

The circular code at the bottom of a card encodes this app's public download
URL: https://apps.apple.com/app/id6795958533. It is a bundled graphic rendered
locally. It can be recognized with WeChat, but is not a standard QR code and is
not recognized by Apple Camera. The app does not require a social SDK or an
online code generator.

All card rendering and saving take place on the device. No screenshots or
card images are uploaded by the app.

The app includes 261 reviewed bilingual phrases and bundled offline data.
https://oraculo-corpus.vercel.app/oraculo/ serves static phrase and calendar
JSON only, not executable code. Both files are validated and activated together.
The app and widgets share the same content release.

https://api.open-meteo.com/ provides weather and elevation only after location
context is enabled. Coordinates are rounded before requests.

The app is iPhone-only. There is no paid content, purchase, subscription,
advertising, user-generated content, third-party analytics, or cross-app
tracking.
