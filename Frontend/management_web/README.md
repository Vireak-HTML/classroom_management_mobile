# ClassMaster portal

Flutter web app for School Directors and Branch Managers. How to run and release it is in the
[README of the project](../../README.md).

- `lib/services/api_service.dart` makes every request to the API and keeps the session.
- `.env` holds the address of the API and is public, because browsers download it.
- `scripts/build_portal.sh` in the root of the repository builds the version that Vercel serves (`vercel.json`).
