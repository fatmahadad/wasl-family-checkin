import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/contacts.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String storageKey = 'wasl.people.v1';

  PeopleBook _book = PeopleBook();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(storageKey);
    PeopleBook loaded = PeopleBook();
    if (raw != null && raw.isNotEmpty) {
      try {
        loaded = PeopleBook.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        loaded = PeopleBook();
      }
    }
    if (!mounted) return;
    setState(() {
      _book = loaded;
      _loading = false;
    });
  }

  Future<void> _save(PeopleBook book) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(book.toJson()));
    if (!mounted) return;
    setState(() => _book = book);
  }

  Future<void> _addPerson() async {
    final TextEditingController name = TextEditingController();
    int every = 7;
    final Person? created = await showDialog<Person>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, void Function(void Function()) setLocal) {
            return AlertDialog(
              title: const Text('حد جديد'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: name,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'الاسم',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: every,
                    decoration: const InputDecoration(
                      labelText: 'كل قد إيه',
                      border: OutlineInputBorder(),
                    ),
                    items: const <DropdownMenuItem<int>>[
                      DropdownMenuItem<int>(value: 3, child: Text('كل ٣ أيام')),
                      DropdownMenuItem<int>(value: 7, child: Text('كل أسبوع')),
                      DropdownMenuItem<int>(value: 14, child: Text('كل أسبوعين')),
                      DropdownMenuItem<int>(value: 30, child: Text('كل شهر')),
                    ],
                    onChanged: (int? value) {
                      if (value != null) setLocal(() => every = value);
                    },
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () {
                    final String trimmed = name.text.trim();
                    if (trimmed.isEmpty) return;
                    Navigator.of(context).pop(Person(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      name: trimmed,
                      everyDays: every,
                    ));
                  },
                  child: const Text('ضيف'),
                ),
              ],
            );
          },
        );
      },
    );
    if (created == null) return;
    await _save(_book.add(created));
  }

  String _label(CheckInStatus status) {
    switch (status) {
      case CheckInStatus.never:
        return 'لسه مفيش تواصل';
      case CheckInStatus.overdue:
        return 'متأخرة';
      case CheckInStatus.dueToday:
        return 'النهاردة';
      case CheckInStatus.fine:
        return 'تمام';
    }
  }

  Color _tone(CheckInStatus status, ColorScheme scheme) {
    switch (status) {
      case CheckInStatus.never:
        return scheme.error;
      case CheckInStatus.overdue:
        return scheme.error;
      case CheckInStatus.dueToday:
        return scheme.tertiary;
      case CheckInStatus.fine:
        return scheme.primary;
    }
  }

  String _subtitle(Person person, DateTime today) {
    final int? since = person.daysSince(today);
    final String cadence = 'كل ${person.everyDays} يوم';
    if (since == null) return '$cadence · لسه معملتيش تواصل';
    if (since == 0) return '$cadence · اتصلتي النهاردة';
    final int left = person.daysUntilDue(today);
    if (left < 0) return '$cadence · فات ${-left} يوم';
    return '$cadence · آخر مرة من $since يوم';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DateTime today = DateTime.now();
    final List<Person> people = _book.byUrgency(today);
    final int overdue = _book.countOf(CheckInStatus.overdue, today) +
        _book.countOf(CheckInStatus.never, today);
    final int dueToday = _book.countOf(CheckInStatus.dueToday, today);

    return Scaffold(
      appBar: AppBar(title: const Text('وصل')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPerson,
        icon: const Icon(Icons.person_add_alt),
        label: const Text('حد جديد'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : people.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'ضيفي اللي بتطمني عليهم، وحددي كل قد إيه. وصل بيفضل فاكرلك مين بقاله فترة ومين فات ميعاده.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        _chip(theme, 'متأخرة $overdue', theme.colorScheme.error),
                        const SizedBox(width: 8),
                        _chip(theme, 'النهاردة $dueToday', theme.colorScheme.tertiary),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...people.map((Person person) {
                      final CheckInStatus status = person.status(today);
                      final Color tone = _tone(status, theme.colorScheme);
                      return Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.4),
                        child: ListTile(
                          title: Text(person.name),
                          subtitle: Text(_subtitle(person, today)),
                          leading: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: tone.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _label(status),
                              style: theme.textTheme.labelSmall
                                  ?.copyWith(color: tone),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              TextButton(
                                onPressed: () =>
                                    _save(_book.checkIn(person.id, today)),
                                child: const Text('اتصلت'),
                              ),
                              IconButton(
                                tooltip: 'حذف',
                                onPressed: () => _save(_book.remove(person.id)),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
    );
  }

  Widget _chip(ThemeData theme, String text, Color tone) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: theme.textTheme.labelMedium?.copyWith(color: tone)),
    );
  }
}
