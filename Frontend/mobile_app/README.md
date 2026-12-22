# ClassMaster mobile app

Flutter app for teachers and students. How to run and release it is in the
[README of the project](../../README.md) and the [release guide](../../RELEASE.md).

- `lib/services/api.dart` makes every request to the API and keeps the session in secure storage.
- `lib/widgets/loads.dart` is how a screen loads, refreshes and shows an error with "Try again".
- `lib/widgets/ui.dart` has the shared cards, rows, buttons and fields; colors are in `lib/theme/`.
- `test/support.dart` starts the whole app against a made-up API, on a small phone screen.
- `.env` holds the address of the API. It is built into the app, so build again after changing it.
