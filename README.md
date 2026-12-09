# Pocket Buddy Hub

Official firmware distribution, app catalog, and one-click Web Serial flasher for **Pocket Buddy** e-ink devices.

Live site (GitHub Pages): **https://vfongmala.github.io/pocket-buddy-hub/**

## Contents
- `firmware.json` - Latest Base OS firmware metadata & SHA-256 checksums (used by Sticky Online Pull OTA)
- `apps.json` - Installable `.pba` app catalog (used by the web portal and future Android companion app)
- `flash-manifest.json` - ESP Web Tools manifest for initial USB flashing from Chrome/Edge
- `index.html` - Browser Web Serial flasher & download portal
- `releases/` - Published firmware `.bin` images and first-party `.pba` app bundles

## Publishing a New Release
From the umbrella workspace (`reTerminalStickyProjs`), after building firmware and apps:
```bash
./hub/pocket-buddy-hub/scripts/publish_release.sh 0.3.0
```
Then commit and push `pocket-buddy-hub` to update GitHub Pages.

## Submitting a Community App
1. Build your `.pba` app bundle using `pocket-buddy-apps` (`HostApi` v2).
2. Host your `.pba` release asset on your own GitHub repository.
3. Open a pull request adding an entry to `apps.json` with your app's `id`, `name`, `version`, `min_host_api`, `requires`, `url`, and `sha256`.
