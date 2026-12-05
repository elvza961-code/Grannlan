# App icon and app name

The icon is a sand-coloured house with an amber points coin, on forest green (`#1E6B47`). The SVG masters are in this folder, and `png/` holds the exported files.

## App name

The app shows a Swedish name on Swedish devices and an English name everywhere else. Both names live only in `apps/mobile/brand.json` (`appNameSv`, `appNameEn`). `app.config.js` passes them to the iOS locales and to the Android plugin, so don't hard-code either name anywhere else. The English name is still being chosen.

## Wiring

The harness has wired this in under GL-78 in `apps/mobile`: icons, splash, adaptive icon, `brand.json`, `app.config.js`, the plugin, and the web manifest with `favicon.svg` and `apple-touch-icon` in `public/`. This folder keeps only the SVG masters and the PNG exports.

## Sizes

| File                           | Size     | Use                                                             |
| ------------------------------ | -------- | --------------------------------------------------------------- |
| `icon.png`                     | 1024     | iOS and the app stores (full square; the OS rounds the corners) |
| `android-icon-foreground.png`  | 1024     | Adaptive icon foreground, kept inside the 66% safe zone         |
| `android-icon-background.png`  | 1024     | Solid `#1E6B47`                                                 |
| `android-icon-monochrome.png`  | 1024     | Android 13+ themed icons                                        |
| `favicon.png`                  | 48       | Expo web favicon                                                |
| `icon-192.png`, `icon-512.png` | 192, 512 | PWA                                                             |
| `maskable-512.png`             | 512      | PWA maskable                                                    |
| `apple-touch-icon.png`         | 180      | iOS home screen from Safari                                     |
