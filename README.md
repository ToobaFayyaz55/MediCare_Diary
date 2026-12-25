# MediCare Diary

A Flutter app for keeping track of a family's medicines. Each person has their own schedule, the phone reminds you when a dose is due, and a diary shows which doses were taken or missed. Everything stays on the device in SQLite.

**[Watch the 27-second demo](docs/demo.mp4)** (recorded from the web build with sample data)

| People | Add medicine | Schedule | Diary |
| --- | --- | --- | --- |
| ![List of people](docs/people.png) | ![Add medicine form](docs/add-medicine.png) | ![Doses for today and tomorrow](docs/schedule.png) | ![Taken and missed doses over seven days](docs/diary.png) |

## Features

- Separate medicine lists for each family member
- Up to six dose times a day, with a start date and an optional end date
- Phone notifications at each dose time, restored after a restart
- One tap to mark a dose as taken, which also cancels its reminder
- A seven-day diary of taken and missed doses
- Edit and delete, with a warning before anything is lost

## How it works

| Folder | Contents |
| --- | --- |
| `lib/model` | People, medicines and doses, with the rules for which doses fall on a day |
| `lib/controller` | SQLite access, app state, reminder planning and notifications |
| `lib/view` | Pages and widgets |

Some decisions worth knowing:

- **Reminders use a rolling window.** Phones limit how many notifications can wait at once, so the app schedules up to 60 doses over the next 14 days and renews them each time it opens. If more doses remain, a final notification asks the user to open the app, so reminders do not stop without warning.
- **Planning is separate from the phone.** `reminder_planner.dart` is plain Dart that returns a list of reminders, so it can be tested without a device.
- **Old data is kept.** Version 1 of the database had one shared list. The upgrade moves those medicines to a person called "My medicines".

## Run it

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.32 or later.

```
flutter pub get
flutter run
```

Reminders are built for Android and iOS. To try the rest of the app in a browser, use `flutter run -d chrome`.

## Tests

```
flutter analyze
flutter test
```

The 22 tests cover dose rules, reminder planning, the database and its upgrade, and the main screens. GitHub Actions runs them on every push and builds an Android APK.

## Limits

- It is a personal diary, not a medical device, and gives no dosage advice.
- If a medicine's times are changed, doses missed before the change no longer appear in the diary.
- The iOS app has not been built or tested yet.

Built with Flutter, sqflite and flutter_local_notifications.
