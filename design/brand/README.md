# App icon and app name

The icon is a sand-coloured house with an amber points coin, on forest green (`#1E6B47`). The SVG masters are in this folder, and `png/` holds the exported files.

## Localized name

| Device language                  | Name under the icon |
| -------------------------------- | ------------------- |
| Swedish (`sv`)                   | Grannlån            |
| English and every other language | Neighborrow         |

## Wiring (apps/mobile)

1. Copy `png/icon.png`, `png/splash-icon.png`, `png/favicon.png` and `png/android-icon-{foreground,background,monochrome}.png` over the files of the same name in `apps/mobile/assets/`.
2. Copy `locales/` to `apps/mobile/locales/` and `withLocalizedAppName.js` to `apps/mobile/plugins/`.
3. In `app.json`:

```json
{
  "expo": {
    "name": "Neighborrow",
    "locales": { "sv": "./locales/sv.json", "en": "./locales/en.json" },
    "ios": {
      "infoPlist": { "CFBundleAllowMixedLocalizations": true, "CFBundleDevelopmentRegion": "en" }
    },
    "android": { "adaptiveIcon": { "backgroundColor": "#1E6B47" } },
    "plugins": ["expo-router", "./plugins/withLocalizedAppName"]
  }
}
```

iOS reads `CFBundleDisplayName` from `locales/*.json`. On Android, the plugin sets `app_name` to Neighborrow and adds `values-sv/strings.xml` with Grannlån. Both changes need a new native build (`expo prebuild` or EAS); they don't show up in Expo Go.

## Web

- Copy `png/icon-192.png`, `png/icon-512.png`, `png/maskable-512.png` and `png/apple-touch-icon.png` to `apps/mobile/public/`, along with `favicon.svg`.
- Serve `manifest.webmanifest` (Grannlån) by default and `manifest.en.webmanifest` (Neighborrow) to browsers whose `Accept-Language` doesn't start with `sv`. A static host can't choose between them, so it falls back to Grannlån.
- The page `<title>` follows the in-app language setting.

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
