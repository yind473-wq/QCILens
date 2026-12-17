# QCI Lens

[简体中文](README.md) | [Builds](https://github.com/yind473-wq/QCILens/actions/workflows/build-ipa.yml) | [Issues](https://github.com/yind473-wq/QCILens/issues)

Experimental, read-only iOS cellular QoS observer. Intended for iOS 16+. Version 0.2.0 preview source is public; the first cloud build and physical-device validation are pending.

## Features in source

- Foreground automatic reads every 3, 10 or 30 seconds.
- Separate uplink/downlink QoS class observations and per-flow details.
- Manual import of system descriptions as a fallback.
- Local deduplicated history (up to 100 structured records) and JSON sharing.

## Build and installation

On a Mac with Xcode, run:

```sh
swift test
brew install xcodegen
xcodegen generate
open QCILens.xcodeproj
```

Choose a legitimate signing team and a physical iPhone. The simulator cannot read modem data.

The GitHub Actions build, when successful, provides a ZIP artifact containing an **unsigned IPA**. It is not directly installable on a regular iPhone. Signing and device authorization are separate requirements.

## Limitations

The app attempts to use an undocumented, read-only CoreTelephony interface; availability can vary by iOS version and signing context. No entitlement or permission bypass is implemented. Missing data is reported rather than fabricated. The system's qci field alone does not establish standardized 5QI, subscription priority or measured network performance.

See [privacy](PRIVACY.md), [device validation](docs/device-validation.md), [contribution guide](CONTRIBUTING.md) and [changelog](CHANGELOG.md).

## Credits and license

The private interface signature is documented in [DevelopCubeLab/CellularInfo](https://github.com/DevelopCubeLab/CellularInfo) (GPL-3.0). QCI Lens is an independent implementation of the focused observer and parser, developed with AI assistance. GPL-3.0-only; see LICENSE.

## Android experimental preview

Independent [Android module](android/README.md) with network-type display, manual import and optional user-authorized read-only root diagnostics. No guaranteed live default-bearer QCI/5QI. [Linux APK build](https://github.com/yind473-wq/QCILens/actions/workflows/build-apk.yml); first build and device validation pending.
