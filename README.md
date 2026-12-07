# Wasl — وصل

A small app for keeping up with the people you mean to check on, that tells you honestly who you have left too long.

## What it does

- Add a person and how often you mean to check in: every 3 days, a week, two weeks or a month.
- Everyone gets a status from today's date: never contacted, overdue, due today, or fine. Overdue also says how many days past the cadence it is.
- The list is ordered by who needs you most: nobody left out first, then the longest overdue, then the ones due today, then the rest.
- One button, "اتصلت", records that you checked in today and resets that person.
- The list is saved on the device with `shared_preferences`, so it is still there next time.

## Built with

Flutter and Dart. The rules live in `lib/logic/contacts.dart` so they can be tested without the UI: days since the last check-in, days until the next one is due, the status, the ordering by urgency and the counts.

```
lib/main.dart                  the app and the right-to-left wrapper
lib/logic/contacts.dart        people, cadence, status, ordering
lib/screens/home_screen.dart   the list and the add-person dialog
test/contacts_test.dart        tests for the rules
```

## Running it

```
flutter test
flutter run -d chrome
```
