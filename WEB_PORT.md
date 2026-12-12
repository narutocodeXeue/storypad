# StoryPad Web Port

This branch starts the web-platform port while preserving the existing Flutter application.

## Current status

- [x] Add the Flutter web entry page.
- [x] Add a web app manifest and scalable app icon.
- [x] Add a GitHub Actions web-build job so browser compiler blockers are visible on the pull request.
- [ ] Replace or abstract the native-only database layer for browsers.
- [ ] Remove direct browser-incompatible platform and filesystem calls from the startup path.
- [ ] Audit plugins and conditionally disable/adapt unsupported device features.
- [ ] Add browser-compatible attachment storage and import/export.
- [ ] Test the app in desktop and mobile browsers.
- [ ] Verify installability and offline behavior before describing this as a finished PWA.

## Build

The web target uses the existing Flutter web entry point. With the Flutter SDK version pinned in `.tool-versions`:

```sh
flutter pub get
flutter build web --release
```

Then serve the contents of `build/web` over HTTP(S). Do not open `index.html` directly from the filesystem.

## Known architectural blockers

The current application is not yet browser-compatible:

1. The main startup path imports and calls `dart:io` APIs, including `Platform.is*`, `Directory`, and `File`. Browsers do not expose the native filesystem, and `Platform.is*` is unsupported on web.
2. The application database is tightly coupled to ObjectBox. The current ObjectBox Flutter package documents Android, iOS, macOS, Linux, and Windows support, but not browser support. A browser persistence implementation is therefore required.
3. The existing `lib/core/databases/adapters/sqlite` implementation is only a placeholder and throws `UnimplementedError`; it is not a ready web database.
4. Several integrations are device-specific (biometrics, native app icons, local notifications, file pickers, maps, purchases, audio/video, and native sharing). Each needs a web implementation, a browser-compatible plugin, or a deliberate web fallback.

These are application architecture tasks, not problems solved by adding a manifest. The web build job is intentionally an early diagnostic gate; it may fail until the blockers above are addressed.

## Porting order

1. Introduce a platform abstraction and a browser-safe startup path.
2. Implement browser persistence and migrate model access away from direct ObjectBox types.
3. Adapt file/attachment handling to browser APIs and browser storage.
4. Audit each plugin and add web-safe fallbacks.
5. Build, test, and tune responsive layouts.
6. Validate PWA installation, update behavior, and offline behavior.

The manifest is initial installation metadata only. It does not by itself provide offline caching or guarantee data durability.
