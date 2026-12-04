# Approved Circular Download Stamp

The bundled radial stamp encodes `https://apps.apple.com/app/id6795958533`.
It is a format-specific circular code, not a standard QR code. On December 3,
the user verified recognition with WeChat camera and image recognition, and
reported that Apple Camera could not recognize it.

The approved card is 1200 x 1600 pixels. The stamp is 160 pixels across,
centered at (600, 1438). The timestamp center is y = 1304, with the same
11 pt light type and secondary color as the English subtitle on the
300 x 400 logical canvas. The stamp and its independent A logo use the
primary text color at 80 percent opacity. The logo diameter is 176 / 600
of the stamp.

`generator-original.svg` and `generator-metadata.json` retain the encoded
source. The source was generated using the public download URL at
`https://wx.xbao.fun/api/encode`, from the project
`https://github.com/AnglerS888/kuima-generator`. No implementation from that
project is included in the app. The logo was composited locally.

The app uses the bundled transparent `ShareSunburstCode` mask and the
separate `ShareQRCodeMark` asset. Card rendering and saving require no
generator or decoder service. Keep the payload and encoded source together
when replacing the stamp.

The retained verification record and JSON reports describe the actual
scanner, polarity, compression, and transparency limits. Format-specific
decoder success does not establish recognition by other camera apps.
