---

sidebar_position: 4
title: Branding & the website
description: Keep the app, launcher, splash and public website in sync. Capture a real board for store screenshots.
---

# Branding & the website

## One game identity

Edit `branding.json` at the root of the generated project. These values are
public and compiled into the app and Worker. Keep deployment settings such as
`APP_HOST` in [app-config.json](./configure.md) and keep package IDs unchanged.

```json
{
	"name": "Harbour",
	"description": "Race to connect two islands.",
	"colors": {
		"primary": "#006A60",
		"background": "#F4F1EA",
		"backgroundDark": "#1B1E24"
	}
}
```

Use six-digit RGB colors. Replace the placeholder PNGs in `app/assets/icon/`.

| File                            | Artwork                                                                             |
| ------------------------------- | ----------------------------------------------------------------------------------- |
| `icon.png`                      | 1024 × 1024 full square icon for web and legacy Android                             |
| `icon_foreground.png`           | 1024 × 1024 transparent adaptive foreground with the mark in the central two thirds |
| `icon_mono.png`                 | Optional 1024 × 1024 monochrome adaptive foreground                                 |
| `splash.png`, `splash_dark.png` | Square marks with padding for the Android 12 mask                                   |

```bash
pnpm run assets generate
pnpm run assets check
```

Commit the results. Generation creates `app/lib/branding.g.dart`, sets the
Android label, updates web metadata and the PWA manifest, and runs
`flutter_launcher_icons` and `flutter_native_splash` with generated YAML files
under `app/`. The dark background sits behind the adaptive icon. Both
background colors feed the splash. Preserve the `eigen:brand` comments when
editing `app/web/index.html`. The [notification icon](./push.md#the-android-notification-icon)
has its own requirements.

The generated `check` script verifies branding inputs and generated metadata
without running the image generators. Inspect the result on a device for
cropping, contrast and platform-specific splash behaviour.

## App theme

In `app/lib/main.dart`, `GameBrand.primary` seeds the light, dark and
high-contrast Material schemes. Start with the supplied theme to keep the
button styles and typography. Test custom colors in all four modes.

```dart
final branding = Branding(
  appName: GameBrand.name,
  seedColor: GameBrand.primary,
  logoBuilder: (context) => Image.asset('assets/mark/logo.png'),
  homeIllustrationBuilder: (context) => Image.asset('assets/mark/home.png'),
  themeBuilder: (base, {required highContrast}) => base.copyWith(
    scaffoldBackgroundColor: base.colorScheme.surfaceContainerLowest,
  ),
);
```

Declare the images in `app/pubspec.yaml`. Use `Theme.of(context).brightness`
to choose artwork. Sign-in, navigation, the first tutorial page and About use
the logo. Empty Home prefers the illustration, then the logo, then the
standard icon.

## Store assets and screenshots

Generation writes the 512 × 512 Play icon to `marketing/icon.png`. Design
your own optional `marketing/feature-graphic.png` (1024 × 500) and
`app/web/og-image.png` (1200 × 630). Generation checks both sizes and
adds the app's share image tag when the image and `APP_HOST` are present.

Edit `app/tool/screenshots.dart` to set up a representative, fictional position
and run `pnpm run assets screenshots`. It renders the game widget with the
real app theme and fonts using Flutter's golden-file tooling. The example
captures a 1080 × 1920 PNG in `marketing/screenshots/`. Add named scenes
for other screens. Capture is manual and independent of the test suite.
Capture and check validate PNG dimensions in that directory against the
[Play phone and tablet bounds](https://support.google.com/googleplay/android-developer/answer/9866151).
Use the PNGs in `marketing/` directly for the listing. The web build exports
the share card. Review transparency, content and cropping before upload. [Play uploads](./store-release.md)
leave listing artwork alone.

## The game's website

`/` opens Flutter. `/download` works before you configure a site. To add
support and legal pages, set `site` on `createEngine` in `server/src/index.ts`.
The scaffold imports `brand` from `../../branding.json`.

```ts
site: {
  tagline: brand.description,
  primaryColor: brand.colors.primary,
  screenshots: ["match.png"],
  operator: {
    name: "Your Company Ltd",
    jurisdiction: "India",
    contactEmail: "help@example.com",
    effectiveDate: "1 July 2026",
  },
},
```

Copy selected screenshots to `app/web/screenshots/`. Run `pnpm run build:web`
to put the Flutter build, icons, share card and selected screenshots in
`server/public/`. Store buttons use [deepLink](./deep-links.md) URLs.

| Path                                               | Served by the Worker                                     |
| -------------------------------------------------- | -------------------------------------------------------- |
| `/download`                                        | App description, screenshots and available store buttons |
| `/support`                                         | Contact address and account deletion help                |
| `/terms`, `/privacy`, `/delete-account`            | Operator-specific templates                              |
| `/robots.txt`, `/sitemap.xml`, `/site.webmanifest` | Discovery and site metadata                              |

### Legal documents

Review the defaults against your sign-in, notification, retention and deletion
flows. For optional services such as payments or analytics, add plain text
to **What we collect** with `site.legal.dataPractices`.

```ts
legal: {
  dataPractices: [
    "If you opt in, Firebase Crashlytics receives crash reports and device details to help us diagnose failures.",
  ],
},
```

To replace a page, supply a trusted HTML fragment in `site.legal.terms`,
`site.legal.privacy` or `site.legal.deleteAccount`. A custom privacy policy
replaces the extra disclosures too. Use `site.supportHtml` for help content.
Never include untrusted player input in these fragments.
Set `site.madeByCredit` to change the footer credit or `null` to hide it.

Configure the site before setting `APP_HOST` to enable the shell's public
links. Keep the public paths in both Wrangler's `run_worker_first` and the
Workbox navigation denylist so the browser opens the document even after
the web app is installed.
