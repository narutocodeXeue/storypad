# StoryPad Web Port

This branch starts the web-platform port while preserving the existing Flutter application.

## Current status

- [x] Add the Flutter web entry page.
- [x] Add a web app manifest and scalable app icon.
- [ ] Generate and verify the Flutter web platform scaffold with the project's pinned Flutter SDK.
- [ ] Audit dependencies and platform-specific APIs for web compatibility.
- [ ] Add browser-compatible persistence and attachment handling where required.
- [ ] Test the app in desktop and mobile browsers.
- [ ] Verify installability and offline behavior before describing this as a finished PWA.

## Build

The web target must be generated with the Flutter SDK version required by the project. From the repository root:

```sh
flutter create --platforms web .
flutter pub get
flutter build web
```

Then serve the contents of `build/web` over HTTP(S). Do not open `index.html` directly from the filesystem.

## Important compatibility note

Adding the web entry point does not automatically make every dependency or native feature browser-compatible. The application currently uses ObjectBox and several device/plugin integrations that require a dedicated compatibility audit. Features that depend on native APIs must be adapted or conditionally disabled for web before the browser build can be considered complete.

The web manifest is a starting point for installation metadata. Production PWA installability, offline caching, icons, and data durability still require validation after a successful web build.
