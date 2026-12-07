import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_family_checkin/logic/contacts.dart';

Person person({int every = 7, DateTime? last, String name = 'ماما', String id = 'p1'}) =>
    Person(id: id, name: name, everyDays: every, lastCheckIn: last);

void main() {
  final DateTime today = DateTime(2026, 12, 7);

  test('days since counts whole days from the last check-in', () {
    expect(person(last: DateTime(2026, 12, 4)).daysSince(today), 3);
    expect(person(last: DateTime(2026, 12, 7, 8)).daysSince(today), 0);
    expect(person().daysSince(today), isNull);
  });

  test('someone never contacted is due now', () {
    final Person p = person();
    expect(p.status(today), CheckInStatus.never);
    expect(p.daysUntilDue(today), 0);
  });

  test('fine while the days are not used up', () {
    final Person p = person(every: 7, last: DateTime(2026, 12, 3));
    expect(p.status(today), CheckInStatus.fine);
    expect(p.daysUntilDue(today), 3);
  });

  test('due today when exactly the cadence has passed', () {
    final Person p = person(every: 7, last: DateTime(2026, 11, 30));
    expect(p.status(today), CheckInStatus.dueToday);
    expect(p.daysUntilDue(today), 0);
  });

  test('overdue counts the days past the cadence', () {
    final Person p = person(every: 7, last: DateTime(2026, 11, 20));
    expect(p.status(today), CheckInStatus.overdue);
    expect(p.daysUntilDue(today), -10);
  });

  test('checking in moves the person to today and clears the overdue', () {
    final Person p = person(every: 7, last: DateTime(2026, 11, 1));
    final Person fresh = p.checkIn(today);
    expect(fresh.status(today), CheckInStatus.fine);
    expect(fresh.daysSince(today), 0);
    expect(p.lastCheckIn, DateTime(2026, 11, 1));
  });

  test('the book puts the never contacted first, then the longest overdue', () {
    final PeopleBook book = PeopleBook(people: <Person>[
      person(id: 'fine', name: 'خالتي', last: DateTime(2026, 12, 6), every: 7),
      person(id: 'late', name: 'تيتا', last: DateTime(2026, 11, 1), every: 7),
      person(id: 'never', name: 'ابن خالتي', every: 30),
      person(id: 'soon', name: 'بابا', last: DateTime(2026, 11, 25), every: 7),
    ]);
    expect(
      book.byUrgency(today).map((Person p) => p.id).toList(),
      <String>['never', 'late', 'soon', 'fine'],
    );
  });

  test('ties inside a group are sorted by name', () {
    final PeopleBook book = PeopleBook(people: <Person>[
      person(id: 'b', name: 'ب', last: DateTime(2026, 11, 1), every: 7),
      person(id: 'a', name: 'أ', last: DateTime(2026, 11, 1), every: 7),
    ]);
    expect(book.byUrgency(today).map((Person p) => p.name).toList(),
        <String>['أ', 'ب']);
  });

  test('counts split the book by status', () {
    final PeopleBook book = PeopleBook(people: <Person>[
      person(id: 'fine', last: DateTime(2026, 12, 6), every: 7),
      person(id: 'late', last: DateTime(2026, 11, 1), every: 7),
      person(id: 'never', every: 7),
      person(id: 'today', last: DateTime(2026, 11, 30), every: 7),
    ]);
    expect(book.countOf(CheckInStatus.overdue, today), 1);
    expect(book.countOf(CheckInStatus.never, today), 1);
    expect(book.countOf(CheckInStatus.dueToday, today), 1);
    expect(book.countOf(CheckInStatus.fine, today), 1);
  });

  test('adding and removing people leaves the old book alone', () {
    final PeopleBook book = PeopleBook();
    final PeopleBook one = book.add(person());
    expect(book.people.length, 0);
    expect(one.people.length, 1);
    expect(one.remove('p1').people.length, 0);
  });

  test('checking in on the book only touches that person', () {
    final PeopleBook book = PeopleBook(people: <Person>[
      person(id: 'a', name: 'أ', last: DateTime(2026, 11, 1)),
      person(id: 'b', name: 'ب', last: DateTime(2026, 11, 1)),
    ]);
    final PeopleBook next = book.checkIn('a', today);
    expect(next.people.firstWhere((Person p) => p.id == 'a').status(today),
        CheckInStatus.fine);
    expect(next.people.firstWhere((Person p) => p.id == 'b').status(today),
        CheckInStatus.overdue);
  });

  test('a book survives a round trip through json', () {
    final PeopleBook book = PeopleBook(people: <Person>[
      person(id: 'a', name: 'أ', last: DateTime(2026, 11, 1)),
      person(id: 'n', name: 'ن', every: 30),
    ]);
    final PeopleBook back = PeopleBook.fromJson(book.toJson());
    expect(back.people.length, 2);
    expect(back.people.first.lastCheckIn, DateTime(2026, 11, 1));
    expect(back.people.last.lastCheckIn, isNull);
    expect(back.people.last.everyDays, 30);
  });
}
