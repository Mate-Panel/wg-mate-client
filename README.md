# Matelink

Matelink is the VPN client for WG-Mate panels. Paste your subscription link or
scan its QR code, and your servers are added automatically.

## Features

- WireGuard, AmneziaWG and OpenVPN
- Sign in with a WG-Mate subscription link or QR code
- Country selection, ping check and one-tap connection to the best server
- Live speed, remaining data and expiry date
- Split tunneling by site and by app, custom DNS and kill switch
- Persian and English

When you sign in, the app sends your phone model, system version, app version
and a device ID to the panel that issued your subscription.

## Build

Qt 6.10 or later, Conan and the Android SDK are required. Other native
dependencies are built from `recipes/` on the first configure.

```bash
deploy/build.sh -t android --abi arm64-v8a
```

Run `deploy/build.sh -h` for all options.

## License

Matelink is a modified version of
[AmneziaVPN](https://github.com/amnezia-vpn/amnezia-client), changed by the
WG-Mate team since December 2026. It is licensed under the
[GNU General Public License v3.0](LICENSE). Third-party components keep their
own licenses, listed in [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

Matelink is not affiliated with or endorsed by Amnezia.
