<div align="center">

<img src="docs/images/logo.png" width="112" alt="Matelink logo">

# Matelink

The VPN client for WG-Mate panels, on Android, Windows and macOS

**English** · [فارسی](README.fa.md)

[**Download**](https://github.com/Mate-Panel/wg-mate-client/releases/latest)

</div>

Paste your subscription link or scan its QR code, and your servers are added
automatically.

<p align="center">
  <img src="docs/images/en-home.png" width="30%" alt="Home page while connected, with live speed, country, ping and data usage">
  <img src="docs/images/en-servers.png" width="30%" alt="Servers page with connection methods and a list of countries with their ping">
  <img src="docs/images/en-account.png" width="30%" alt="Account page with data usage and expiry date">
</p>

## Features

- **Three protocols:** WireGuard, AmneziaWG and OpenVPN
- **Easy sign-in:** with a WG-Mate subscription link or its QR code
- **Best server:** one tap tests your servers and connects to the fastest one
- **Countries:** see the ping of each country and switch between them
- **Your account:** live speed, data usage and expiry date
- **Split tunneling:** by site on every system, by app on Android and Windows
- **Kill switch:** built in on Windows and macOS, with a guide to the system setting on
  Android
- **Hotspot sharing:** let a laptop or TV use the VPN of your Android phone
- **Updates:** download and install new versions inside the Android app
- **Custom DNS**
- **Languages:** Persian and English

## Download

Get the file for your device from the
[latest release](https://github.com/Mate-Panel/wg-mate-client/releases/latest).

| System | Requires | File |
|---|---|---|
| Android | Android 11 or later | `android-universal.apk` for every phone, or a smaller file for yours: `android-arm64-v8a.apk` for most phones, `android-armeabi-v7a.apk` for 32-bit phones |
| Windows | 64-bit Windows 10 or 11 | `windows-x64.msi` |
| macOS | macOS 13 or later, Intel or Apple silicon | `macos-universal.pkg` |

The `x86_64` and `x86` APK files are for emulators and Intel-based devices.

The Windows and macOS versions are new and are not code-signed yet, so the
system shows a warning the first time:

- **Windows:** choose **More info**, then **Run anyway**.
- **macOS:** open **System Settings → Privacy & Security**, then choose
  **Open Anyway**.

<p align="center">
  <img src="docs/images/windows.png" width="36%" alt="Sign-in page on Windows">
  &nbsp;&nbsp;
  <img src="docs/images/macos.png" width="36%" alt="Sign-in page on macOS">
</p>

## Getting started

1. Get your subscription link from your provider.
2. Open Matelink, paste the link or scan its QR code, and choose **Continue**.
3. Press the power button to connect.

## Privacy

When you sign in, the app sends your device model or system name, system
version, app version and a device ID to the panel that issued your
subscription. The app also asks GitHub once a day whether a new version is
available.

## Build

Qt 6.10 or later, Conan 2 and Ninja are required. Other native dependencies are
built from `recipes/` on the first configure.

**Android** also needs the Android SDK and NDK:

```bash
deploy/build.sh -t android --abi arm64-v8a
```

**Windows** also needs Visual Studio 2022 and WiX 4:

```bat
deploy\build.bat --installer wix
```

**macOS** also needs Xcode:

```bash
deploy/build.sh --generator Ninja --installer all
```

Run `deploy/build.sh -h` for all options. The exact steps and versions are in
[`.github/workflows`](.github/workflows).

## License

Matelink is a modified version of
[AmneziaVPN](https://github.com/amnezia-vpn/amnezia-client), changed by the
WG-Mate team since December 2026. It is licensed under the
[GNU General Public License v3.0](LICENSE). Third-party components keep their
own licenses, listed in [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

Matelink is not affiliated with or endorsed by Amnezia.
