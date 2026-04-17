# Publishing AppReclaim

## Recommended distribution

Use a direct-download notarized build for the full version of AppReclaim.

Why:

- the full product works best outside the Mac App Store sandbox
- users can still install a signed and notarized app safely
- you can request the permissions the product needs without App Store feature constraints

## 1. Apple Developer setup

You need:

- an Apple Developer Program membership
- a Developer ID Application certificate
- an app-specific bundle identifier, for example `com.yourcompany.AppReclaim`

## 2. Build a release app bundle

For a shipping build, you should move from the local SwiftPM run bundle to either:

- an Xcode macOS app target for archive/export flows, or
- a dedicated release packaging script that signs the generated `.app`

Recommended long-term path: create an Xcode project around the same source files, archive from Xcode, then export a signed app.

## 3. Sign the app

Example command:

```bash
codesign --force --deep --options runtime --sign "Developer ID Application: Your Name (TEAMID)" dist/AppReclaim.app
```

Notes:

- `--options runtime` enables hardened runtime, which notarization expects
- every nested binary must be signed correctly

## 4. Verify signing

```bash
codesign -dvvv --entitlements :- dist/AppReclaim.app
spctl -a -vv dist/AppReclaim.app
```

## 5. Notarize

Create a zip:

```bash
ditto -c -k --keepParent dist/AppReclaim.app AppReclaim.zip
```

Submit with notarytool:

```bash
xcrun notarytool submit AppReclaim.zip --apple-id "you@example.com" --team-id "TEAMID" --password "app-specific-password" --wait
```

Or use a stored keychain profile:

```bash
xcrun notarytool submit AppReclaim.zip --keychain-profile "notary-profile" --wait
```

## 6. Staple the notarization ticket

```bash
xcrun stapler staple dist/AppReclaim.app
```

## 7. Final validation

```bash
spctl -a -vv dist/AppReclaim.app
```

## 8. Ship it

Good options:

- your own website as a DMG download
- GitHub Releases
- Setapp later if you want subscription distribution

## Mac App Store note

The exact full-featured version of AppReclaim is a weak fit for the Mac App Store because sandbox rules can limit broad filesystem inspection and complete uninstall workflows. If you want an App Store edition later, make it a limited scanner/insights version rather than the full cleanup product.
