<div align="center">

<img src="docs/images/logo.png" width="112" alt="Matelink logo">

# Matelink

The VPN client for WG-Mate panels, on Android, Windows and macOS

**English** · [فارسی](README.fa.md)

**Download:** [Android](https://github.com/Mate-Panel/wg-mate-client/releases/download/v0.2.4/Matelink-0.2.4-android-universal.apk) · [Windows](https://github.com/Mate-Panel/wg-mate-client/releases/download/v0.2.4/Matelink-0.2.4-windows-x64.msi) · [macOS](https://github.com/Mate-Panel/wg-mate-client/releases/download/v0.2.4/Matelink-0.2.4-macos-universal.pkg)

</div>

Paste your subscription link or scan its QR code, and your servers are added
automatically.

<p align="center">
  <img src="docs/images/en-home.png" width="30%" alt="Home page while connected, with live speed, server, ping, remaining data and time">
  <img src="docs/images/en-servers.png" width="30%" alt="Servers page with the best server button, a server list and the connection method">
  <img src="docs/images/en-account.png" width="30%" alt="Account page with data usage and expiry date">
</p>

<p align="center">
  <img src="docs/images/en-desktop.png" width="92%" alt="Desktop window with a side menu, the connect button and the connection details">
</p>

## Features

- **Three protocols:** WireGuard, AmneziaWG and OpenVPN
- **Automatic method:** if one protocol does not connect, the next one is tried
- **Easy sign-in:** with a WG-Mate subscription link or its QR code
- **Best server:** one tap tests your servers and connects to the fastest one
- **Countries:** see the ping of each country and switch between them
- **Your account:** remaining data and time on the home page, kept up to date
  while the app is open
- **Clear messages:** the app says when your data or time has run out
- **Split tunneling:** by site on every system, by app on Android and Windows
- **Kill switch:** built in on Windows and macOS, with a guide to the system setting on
  Android
- **DNS choices:** ready-made options or your own address
- **Hotspot sharing:** let a laptop or TV use the VPN of your Android phone
- **Desktop window:** resizable, with a wide layout and a side menu
- **Updates:** download and install new versions inside the Android app
- **Languages:** Persian and English

## Download

The current version is **0.2.4 Beta**.

| System | Requires | Download |
|---|---|---|
| Android, every phone | Android 9 or later | [android-universal.apk](https://github.com/Mate-Panel/wg-mate-client/releases/download/v0.2.4/Matelink-0.2.4-android-universal.apk) |
| Android, most phones (smaller file) | Android 9 or later | [android-arm64-v8a.apk](https://github.com/Mate-Panel/wg-mate-client/releases/download/v0.2.4/Matelink-0.2.4-android-arm64-v8a.apk) |
| Android, 32-bit phones | Android 9 or later | [android-armeabi-v7a.apk](https://github.com/Mate-Panel/wg-mate-client/releases/download/v0.2.4/Matelink-0.2.4-android-armeabi-v7a.apk) |
| Windows | 64-bit Windows 10 or 11 | [windows-x64.msi](https://github.com/Mate-Panel/wg-mate-client/releases/download/v0.2.4/Matelink-0.2.4-windows-x64.msi) |
| macOS | macOS 13 or later, Intel or Apple silicon | [macos-universal.pkg](https://github.com/Mate-Panel/wg-mate-client/releases/download/v0.2.4/Matelink-0.2.4-macos-universal.pkg) |

For emulators and Intel-based Android devices, use
[x86_64](https://github.com/Mate-Panel/wg-mate-client/releases/download/v0.2.4/Matelink-0.2.4-android-x86_64.apk) or [x86](https://github.com/Mate-Panel/wg-mate-client/releases/download/v0.2.4/Matelink-0.2.4-android-x86.apk). Older versions and
checksums are on the [releases page](https://github.com/Mate-Panel/wg-mate-client/releases).

The Windows and macOS versions are not code-signed yet, so the system shows a
warning the first time:

- **Windows:** choose **More info**, then **Run anyway**.
- **macOS:** open **System Settings → Privacy & Security**, then choose
  **Open Anyway**.

## Getting started

1. Get your subscription link from your provider.
2. Open Matelink, paste the link or scan its QR code, and choose **Continue**.
3. Press the power button to connect.

## Privacy

When you sign in and each time the app refreshes your subscription, it sends
your device model or system name, system version, app version and a device ID to
the panel that issued your subscription. The app also asks GitHub once a day whether a new version is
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
