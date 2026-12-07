/// The rules for keeping up with people: how often you mean to check in on
/// each one, and who is overdue today.
library;

DateTime dateOnly(DateTime day) => DateTime(day.year, day.month, day.day);

enum CheckInStatus { never, overdue, dueToday, fine }

class Person {
  Person({
    required this.id,
    required this.name,
    required this.everyDays,
    DateTime? lastCheckIn,
  }) : lastCheckIn = lastCheckIn == null ? null : dateOnly(lastCheckIn);

  final String id;
  final String name;

  /// How many days you mean to leave between check-ins.
  final int everyDays;

  /// The day you last checked in, or null if you never have.
  final DateTime? lastCheckIn;

  int? daysSince(DateTime today) {
    if (lastCheckIn == null) return null;
    return dateOnly(today).difference(lastCheckIn!).inDays;
  }

  /// Days until the next check-in is due. Negative means overdue, zero means
  /// due today. Someone never contacted is always due now.
  int daysUntilDue(DateTime today) {
    final int? since = daysSince(today);
    if (since == null) return 0;
    return everyDays - since;
  }

  CheckInStatus status(DateTime today) {
    if (lastCheckIn == null) return CheckInStatus.never;
    final int left = daysUntilDue(today);
    if (left < 0) return CheckInStatus.overdue;
    if (left == 0) return CheckInStatus.dueToday;
    return CheckInStatus.fine;
  }

  Person checkIn(DateTime day) => Person(
        id: id,
        name: name,
        everyDays: everyDays,
        lastCheckIn: dateOnly(day),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'everyDays': everyDays,
        'lastCheckIn': lastCheckIn?.toIso8601String(),
      };

  static Person fromJson(Map<String, dynamic> json) {
    final String? last = json['lastCheckIn'] as String?;
    return Person(
      id: json['id'] as String,
      name: json['name'] as String,
      everyDays: json['everyDays'] as int,
      lastCheckIn: last == null ? null : DateTime.parse(last),
    );
  }
}

class PeopleBook {
  PeopleBook({List<Person> people = const <Person>[]})
      : people = List<Person>.unmodifiable(people);

  final List<Person> people;

  int _rank(Person person, DateTime today) {
    switch (person.status(today)) {
      case CheckInStatus.never:
        return 0;
      case CheckInStatus.overdue:
        return 1;
      case CheckInStatus.dueToday:
        return 2;
      case CheckInStatus.fine:
        return 3;
    }
  }

  /// Most urgent first: nobody left out at the top, then the longest overdue,
  /// then the ones due today, then the ones still fine.
  List<Person> byUrgency(DateTime today) {
    final List<Person> sorted = List<Person>.of(people);
    sorted.sort((Person a, Person b) {
      final int byRank = _rank(a, today).compareTo(_rank(b, today));
      if (byRank != 0) return byRank;
      final int byDue = a.daysUntilDue(today).compareTo(b.daysUntilDue(today));
      if (byDue != 0) return byDue;
      return a.name.compareTo(b.name);
    });
    return sorted;
  }

  int countOf(CheckInStatus status, DateTime today) =>
      people.where((Person p) => p.status(today) == status).length;

  int get dueCount => people
      .where((Person p) => p.status(dateOnly(DateTime.now())) != CheckInStatus.fine)
      .length;

  PeopleBook add(Person person) =>
      PeopleBook(people: <Person>[...people, person]);

  PeopleBook remove(String id) => PeopleBook(
      people: people.where((Person p) => p.id != id).toList());

  PeopleBook checkIn(String id, DateTime day) => PeopleBook(
        people: people
            .map((Person p) => p.id == id ? p.checkIn(day) : p)
            .toList(),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'people': <Map<String, dynamic>>[
          for (final Person person in people) person.toJson(),
        ],
      };

  static PeopleBook fromJson(Map<String, dynamic> json) {
    final List<dynamic> rows = (json['people'] as List<dynamic>?) ?? <dynamic>[];
    return PeopleBook(
      people: <Person>[
        for (final dynamic row in rows)
          Person.fromJson(row as Map<String, dynamic>),
      ],
    );
  }
}
