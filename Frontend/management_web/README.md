# ClassMaster portal

Flutter web app for School Directors and Branch Managers. How to run and release it is in the
[README of the project](../../README.md).

## Where things are

| Folder | What it holds |
| --- | --- |
| `lib/app/` | The app itself: addresses (`router.dart`), the frame around every page (`shell.dart`, `menu.dart`, `top_bar.dart`) and signing out after a quiet time |
| `lib/features/` | One folder per part of the school, such as `students` or `finance`: its pages and an `_api.dart` file with its requests |
| `lib/widgets/` | Building blocks used by more than one feature, such as `AppPage`, `AppTable`, `AppForm` and `AppButton` |
| `lib/core/` | No pages: colors, formats, access rules, the browser and `api/api_service.dart`, which sends every request and keeps the session |

Each folder may use the ones below it in this order: `app`, `features`, `widgets`, `core`.

`.env` holds the address of the API and is public, because browsers download it.
`scripts/build_portal.sh` in the root of the repository builds the version that Render serves.

## Adding a page

1. Put the page in its feature folder and give its state `with ApiScreen`, which loads the data and
   shows the loading, error and "try again" states.
2. Return an `AppPage` with a title. It adds the breadcrumbs, scrolling and the browser tab title.
3. Add its address to `lib/app/router.dart`, and to `lib/app/menu.dart` if it belongs in the menu.
4. Add it to `samplePages` in `test/sample_data.dart`. `test/layout_test.dart` then checks it from
   phone to desktop width, with doubled text, and for buttons without a name.
