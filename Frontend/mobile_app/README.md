# ClassMaster mobile app

Flutter app for teachers and students. How to run and release it is in the
[README of the project](../../README.md) and the [release guide](../../RELEASE.md).

- `lib/services/api.dart` makes every request to the API and keeps the session in secure storage.
- `lib/widgets/loads.dart` is how a screen loads, refreshes and shows an error with "Try again".
- `lib/widgets/ui.dart` gives a screen all the shared widgets below; colors and spacing are in `lib/theme/`.
  Look here before making something new:
  - `page.dart`, `states.dart`: the frame of a page, and what it shows while loading, empty or failed.
  - `cards.dart`, `rows.dart`, `people.dart`, `labels.dart`: cards, list rows, avatars, titles and pills.
  - `form.dart`, `fields.dart`, `choices.dart`, `buttons.dart`: forms, which show errors at the field
    and ask before what was typed is lost.
  - `school.dart`: what belongs to a class, such as its card, its students and the state of work.
- The help articles in the database name buttons of this app, such as "Submit attendance". Change
  both together.
- `test/support.dart` starts the whole app against a made-up API, on a small phone screen.
- `.env` holds the address of the API. It is built into the app, so build again after changing it.
