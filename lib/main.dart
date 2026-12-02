import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const FitApp());

class FitApp extends StatelessWidget {
  const FitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fit Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class Workout {
  final String id;
  final String name;
  final int sets;
  final int reps;
  final double weight; // kg, 0 for bodyweight
  final DateTime date;

  const Workout({
    required this.id,
    required this.name,
    required this.sets,
    required this.reps,
    required this.weight,
    required this.date,
  });

  double get volume => sets * reps * weight;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sets': sets,
        'reps': reps,
        'weight': weight,
        'date': date.toIso8601String(),
      };

  factory Workout.fromJson(Map<String, dynamic> j) => Workout(
        id: j['id'] as String,
        name: j['name'] as String,
        sets: j['sets'] as int,
        reps: j['reps'] as int,
        weight: (j['weight'] as num).toDouble(),
        date: DateTime.parse(j['date'] as String),
      );
}

const _dayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String _two(int n) => n.toString().padLeft(2, '0');
String _fmtDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Workout> _workouts = [];
  // weekday (1 = Monday ... 7 = Sunday) -> planned workout text
  Map<int, String> _schedule = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final workoutsRaw = prefs.getString('workouts');
    final scheduleRaw = prefs.getString('schedule');

    final workouts = workoutsRaw == null
        ? <Workout>[]
        : (jsonDecode(workoutsRaw) as List)
            .map((e) => Workout.fromJson(e as Map<String, dynamic>))
            .toList();

    final schedule = <int, String>{};
    if (scheduleRaw != null) {
      (jsonDecode(scheduleRaw) as Map<String, dynamic>).forEach((k, v) {
        schedule[int.parse(k)] = v as String;
      });
    }

    setState(() {
      _workouts = workouts;
      _schedule = schedule;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'workouts', jsonEncode(_workouts.map((w) => w.toJson()).toList()));
    await prefs.setString('schedule',
        jsonEncode(_schedule.map((k, v) => MapEntry(k.toString(), v))));
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _addWorkout() async {
    final name = TextEditingController();
    final sets = TextEditingController();
    final reps = TextEditingController();
    final weight = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log workout'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Exercise'),
                textCapitalization: TextCapitalization.sentences,
              ),
              TextField(
                controller: sets,
                decoration: const InputDecoration(labelText: 'Sets'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: reps,
                decoration: const InputDecoration(labelText: 'Reps'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: weight,
                decoration:
                    const InputDecoration(labelText: 'Weight in kg (0 = bodyweight)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    final setsValue = int.tryParse(sets.text.trim());
    final repsValue = int.tryParse(reps.text.trim());
    final weightValue =
        double.tryParse(weight.text.trim().isEmpty ? '0' : weight.text.trim());

    if (name.text.trim().isEmpty ||
        setsValue == null ||
        repsValue == null ||
        weightValue == null ||
        setsValue <= 0 ||
        repsValue <= 0 ||
        weightValue < 0) {
      _showMessage('Please enter a name and valid numbers.');
      return;
    }

    setState(() {
      _workouts.add(Workout(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: name.text.trim(),
        sets: setsValue,
        reps: repsValue,
        weight: weightValue,
        date: DateTime.now(),
      ));
    });
    _save();
  }

  void _deleteWorkout(Workout w) {
    setState(() => _workouts.removeWhere((x) => x.id == w.id));
    _save();
  }

  Future<void> _editSchedule(int weekday) async {
    final controller = TextEditingController(text: _schedule[weekday] ?? '');
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_dayNames[weekday - 1]),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
              hintText: 'e.g. Chest and triceps (leave empty for rest day)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (text == null) return;
    setState(() {
      if (text.isEmpty) {
        _schedule.remove(weekday);
      } else {
        _schedule[weekday] = text;
      }
    });
    _save();
  }

  // ---------- Tabs ----------

  Widget _logTab() {
    final sorted = [..._workouts]..sort((a, b) => b.date.compareTo(a.date));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _addWorkout,
              icon: const Icon(Icons.add),
              label: const Text('Log workout'),
            ),
          ),
        ),
        Expanded(
          child: sorted.isEmpty
              ? const Center(child: Text('No workouts yet.'))
              : ListView.builder(
                  itemCount: sorted.length,
                  itemBuilder: (context, i) {
                    final w = sorted[i];
                    final weightText =
                        w.weight == 0 ? 'bodyweight' : '${w.weight} kg';
                    return Dismissible(
                      key: ValueKey(w.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red.shade400,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) => _deleteWorkout(w),
                      child: ListTile(
                        title: Text(w.name),
                        subtitle: Text(
                            '${w.sets} x ${w.reps} • $weightText • ${_fmtDate(w.date)}'),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _scheduleTab() {
    return ListView(
      children: List.generate(7, (i) {
        final weekday = i + 1;
        final plan = _schedule[weekday];
        return ListTile(
          leading: CircleAvatar(child: Text(_dayNames[i].substring(0, 1))),
          title: Text(_dayNames[i]),
          subtitle: Text(plan ?? 'Rest day'),
          trailing: const Icon(Icons.edit, size: 18),
          onTap: () => _editSchedule(weekday),
        );
      }),
    );
  }

  Widget _progressTab() {
    final today = _dayOnly(DateTime.now());
    final days = List.generate(7, (i) => DateTime(today.year, today.month, today.day - (6 - i)));

    final perDay = days
        .map((d) => _workouts.where((w) => _dayOnly(w.date) == d).length)
        .toList();
    final weekStart = days.first;
    final thisWeek = _workouts.where((w) => !_dayOnly(w.date).isBefore(weekStart));
    final weekVolume = thisWeek.fold<double>(0, (sum, w) => sum + w.volume);
    final maxCount = perDay.fold<int>(1, (m, c) => c > m ? c : m);

    // best weight per exercise
    final best = <String, double>{};
    for (final w in _workouts) {
      final key = w.name.toLowerCase();
      if (w.weight > (best[key] ?? 0)) best[key] = w.weight;
    }
    final bestEntries = best.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: _statCard('Last 7 days', '${thisWeek.length}', 'workouts')),
            const SizedBox(width: 12),
            Expanded(
                child: _statCard('Volume', weekVolume.toStringAsFixed(0), 'kg lifted')),
          ],
        ),
        const SizedBox(height: 20),
        Text('Workouts per day', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        SizedBox(
          height: 130,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (i) {
              final height = 90.0 * perDay[i] / maxCount;
              return Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('${perDay[i]}'),
                  const SizedBox(height: 4),
                  Container(
                    width: 26,
                    height: perDay[i] == 0 ? 4 : height,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(_dayNames[days[i].weekday - 1].substring(0, 3),
                      style: const TextStyle(fontSize: 12)),
                ],
              );
            }),
          ),
        ),
        const SizedBox(height: 20),
        Text('Personal bests (weight)',
            style: Theme.of(context).textTheme.titleMedium),
        if (bestEntries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Log a workout with weight to see your records.'),
          ),
        ...bestEntries.map((e) => ListTile(
              dense: true,
              leading: const Icon(Icons.emoji_events_outlined),
              title: Text(e.key),
              trailing: Text('${e.value} kg'),
            )),
      ],
    );
  }

  Widget _statCard(String title, String value, String unit) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 6),
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            Text(unit),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Fit Tracker'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.fitness_center), text: 'Log'),
              Tab(icon: Icon(Icons.calendar_month), text: 'Schedule'),
              Tab(icon: Icon(Icons.show_chart), text: 'Progress'),
            ],
          ),
        ),
        body: TabBarView(
          children: [_logTab(), _scheduleTab(), _progressTab()],
        ),
      ),
    );
  }
}
