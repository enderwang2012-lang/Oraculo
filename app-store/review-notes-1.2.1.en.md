ORACULO 1.2.1 (11)

This maintenance update bundles corpus/calendar v18 with 323 reviewed
bilingual phrases, including 62 winter phrases. It improves phrase variety
and future widget scheduling.

Optional weather context now distinguishes clear, cloudy, overcast, rain,
snow, and fog, and recognizes strong wind and freezing temperatures.
After the user enables location context, rain, snow, fog, or strong wind
can replace the current phrase with a matching phrase once per day and
sync it to widgets. Exclusive holiday/date content still takes priority.
Future widget entries use the forecast for their own date, not today's
current weather. Expired weather is excluded from phrase selection.

No account, registration, login, credentials, or sample files are required.

1. Launch the app to see a Chinese and English phrase, color, and clock.
2. Press and hold the layered mark at the bottom to change phrase and color.
3. Swipe downward with three fingers to open a portrait phrase card.
   A normal iOS screenshot also opens the card after leaving the screenshot
   editor. The card keeps its original phrase, color, and timestamp.
4. Tap the download icon below the card to save a 1200 x 1600 PNG to Photos.
   The app requests Add Photos Only permission and does not read the library.
   Declining permission does not prevent viewing or closing the card.
5. Tap the close icon to return to the main screen.
6. Add Oraculo through the standard Home Screen or Lock Screen widget gallery.
7. Location context is optional and disabled by default. Tap the location
   icon at the top right to request iOS location permission directly.
   There is no custom dialog before the system request. Declining returns
   to the main screen; only a later tap offers a Settings link.
8. After allowing location, tap the same icon to disable context and clear
   cached coordinates, weather, forecasts, region, elevation, and grid data.
   All core phrase, card, and widget features work without location access.

With VoiceOver, use the phrase's "生成分享卡" custom action.
Reduce Motion uses a brief fade for the card.

The circular download stamp is a bundled graphic pointing to
https://apps.apple.com/app/id6795958533. WeChat can recognize it, but it is
not a standard QR code and Apple Camera does not recognize it.
The app has no social SDK or online image generator. Cards are rendered
and saved on the device; no screenshots or card images are uploaded.

https://oraculo-corpus.vercel.app/oraculo/ serves static phrase and calendar
JSON only, not executable code. The app validates and activates both files
together. The app and widgets share the same content release.

Only after location context is enabled, rounded approximate coordinates
are sent to https://api.open-meteo.com/ for current weather, forecasts,
and elevation. There is no background location permission request.
Offline use continues with bundled phrases, colors, and calendar data.

The app is iPhone-only, free, and contains no paid content, purchases,
subscriptions, advertising, user-generated content, third-party analytics,
or cross-app tracking.
