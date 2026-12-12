# StoryPad Web Port

This branch now contains an isolated browser-first notes MVP alongside the original native StoryPad app.

## Browser MVP

The browser build uses a separate entry point, `lib/web_main.dart`, so native ObjectBox and device-only app startup are not pulled into the browser compilation. The initial browser experience supports:

- Creating, editing, searching, and deleting text notes.
- Automatic saving while typing.
- Reopening the browser and finding previously saved notes on the same browser profile.
- Responsive layouts for narrow and wide screens.

Notes are currently stored in browser local storage. This is an initial persistence layer with browser storage limits; it is not yet IndexedDB, encrypted storage, cloud sync, or a substitute for a verified backup. Clearing browser site data can remove these notes. Do not store sensitive information in this MVP.

## Build

With the Flutter SDK version pinned in `.tool-versions`:

```sh
flutter pub get
flutter build web --release --target lib/web_main.dart
```

Serve `build/web` over HTTP(S). Do not open `index.html` directly from the filesystem.

## Architecture and next steps

The original `lib/main.dart` application remains the native app entry point and continues to use ObjectBox. The browser MVP deliberately has its own entry point and note model/store; this avoids loading native-only code into the web build while the full application database is being ported.

This is a practical first milestone, not the complete StoryPad web port. The next stages are:

1. Replace local-storage persistence with IndexedDB and add storage tests.
2. Reuse StoryPad's existing note model, editor, and visual components through a platform-neutral repository boundary.
3. Add tags, archives, richer note content, and attachments.
4. Adapt browser file handling and audit web support for each plugin.
5. Add optional cloud backup/sync and evaluate end-to-end encryption as a separate security design.
6. Validate installation, offline behavior, accessibility, and browser compatibility.

## Known native-app blockers

The original application still has native-only dependencies and startup code, including ObjectBox FFI, `dart:io` filesystem operations, and device-specific integrations. The standard `lib/main.dart` entry point is therefore not the browser target yet. The GitHub Actions browser job explicitly builds `lib/web_main.dart`; native tests and analysis continue to cover the original app.

The web manifest is installation metadata only. It does not itself provide offline caching or guarantee data durability.
