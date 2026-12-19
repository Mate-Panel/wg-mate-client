# Matelink Privacy Policy

Effective date: 19 December 2026

Matelink (package name `com.matelink.app`) is a free and open-source VPN client published by the WG-Mate team. It connects you to VPN servers run by your own subscription provider.

## Data the app sends to your provider

When you enter a subscription link, and each time the app refreshes your subscription, the app sends this data to the panel address in that link:

- A device identifier (on Android, the Android ID)
- Your device model
- Your operating system name and version
- The app version

Your provider uses it to show and manage the devices that use your subscription. As with any internet connection, the provider also sees your IP address.

The app receives your username, data usage, expiry date and server settings from the provider.

## VPN traffic

On Android, the app uses VpnService to create an encrypted tunnel between your device and your provider's server. Traffic that you send through the VPN passes through that server. The app does not record, sell or share your traffic, and does not use it for advertising. Your provider's own privacy policy applies to its servers.

## Connection checks and DNS

To measure ping, the app sends a small request to `cp.cloudflare.com`. If you choose another DNS server in the app, your DNS requests may go to that DNS provider.

## Data that stays on your device

- **Subscription link, servers and settings:** stored on your device until you sign out or remove the app.
- **Installed apps:** the list of apps you can open is read only to let you choose which apps use the VPN. It is not sent anywhere.
- **Camera:** used only to scan a QR code. Pictures are not saved or sent.
- **Logs:** off by default. If you turn them on, they stay on your device and are deleted after 14 days. They leave your device only if you share them yourself.

## What the app does not do

The app has no ads, no analytics and no tracking, and it does not sell data.

## Security

VPN traffic is encrypted between your device and the VPN server. Requests to the panel are encrypted when your provider's link starts with `https`.

## Deleting your data

Sign out or remove the app to delete the data on your device. To delete data held by your provider, such as your device record, contact your provider.

## Children

Matelink is not directed at children.

## Changes

Changes to this policy are published on this page with a new effective date.

## Contact

- Telegram: [@wgmatesupport](https://t.me/wgmatesupport)
- GitHub: [open an issue](https://github.com/Mate-Panel/wg-mate-client/issues)
