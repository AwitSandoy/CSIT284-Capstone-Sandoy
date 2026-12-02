import 'dart:async';
import 'package:flutter/material.dart';
import '../models/class_schedule.dart';
import '../models/realtime_database_service.dart';
import '../widgets/schedule_card.dart';
import 'class_form_screen.dart';
import 'timetable_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final RealtimeDatabaseService _databaseService = RealtimeDatabaseService();
  late final Stream<List<ClassSchedule>> _classesStream;
  StreamSubscription<List<ClassSchedule>>? _classesSubscription;
  List<ClassSchedule> _latestClasses = [];

  Timer? _reminderTimer;
  final Set<String> _notifiedClassKeys = {};

  @override
  void initState() {
    super.initState();
    _classesStream = _databaseService.getClassesStream();
    _classesSubscription = _classesStream.listen((classes) {
      _latestClasses = classes;
      _checkUpcomingClasses();
    });
    _startReminderWatcher();
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    _classesSubscription?.cancel();
    super.dispose();
  }

  void _startReminderWatcher() {
    _checkUpcomingClasses();
    _reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkUpcomingClasses();
    });
  }

  String _getCurrentDayName() {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[DateTime.now().weekday - 1];
  }

  DateTime? _parseTodayStartTime(String formatted, DateTime now) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(formatted.trim());
    if (match == null) return null;

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();

    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;

    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  void _checkUpcomingClasses() {
    if (!mounted) return;
    final now = DateTime.now();
    final todayName = _getCurrentDayName();

    for (final item in _latestClasses) {
      if (item.dayOfWeek != todayName) continue;
      final startDt = _parseTodayStartTime(item.startTime, now);
      if (startDt == null) continue;

      final diffMinutes = startDt.difference(now).inMinutes;
      final alertKey = '${item.id}_${item.startTime}';

      if (diffMinutes >= 0 &&
          diffMinutes <= 10 &&
          !_notifiedClassKeys.contains(alertKey)) {
        _notifiedClassKeys.add(alertKey);
        _showReminderDialog(context, item);
        break;
      }
    }
  }

  void _showReminderDialog(BuildContext context, ClassSchedule item) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          icon: const Icon(Icons.notifications_active),
          title: const Text('10-Minute Class Reminder'),
          content: Text(
            'Upcoming class in 10 minutes:\n\n'
            '${item.subjectCode}: ${item.subjectName}\n'
            'Time: ${item.startTime} - ${item.endTime}\n'
            'Room: ${item.room}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Dismiss Reminder'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = _getCurrentDayName();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mandela - Today\'s Classes'),
        actions: [
          IconButton(
            tooltip: 'Seed Dummy Classes to Realtime Database',
            icon: const Icon(Icons.cloud_upload),
            onPressed: () async {
              try {
                await _databaseService.seedDummyData();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Seeded classes to Realtime Database.'),
                    ),
                  );
                }
              } catch (e) {
                debugPrint('Seed error: $e');
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to seed classes: $e'),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ClassFormScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Class Schedule'),
      ),
      body: StreamBuilder<List<ClassSchedule>>(
        stream: _classesStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final allClasses = snapshot.data ?? [];
          final todaysClasses =
              allClasses.where((c) => c.dayOfWeek == today).toList();

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (todaysClasses.isNotEmpty)
                  Card(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: ListTile(
                      leading: const Icon(Icons.alarm),
                      title: Text(
                        'Next Reminder: ${todaysClasses.first.subjectCode} at ${todaysClasses.first.startTime}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'Room ${todaysClasses.first.room} • 10-minute alert ready',
                      ),
                      trailing: TextButton(
                        onPressed: () =>
                            _showReminderDialog(context, todaysClasses.first),
                        child: const Text('Preview Alert'),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Text(
                  'Classes Scheduled for Today ($today)',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: todaysClasses.isEmpty
                      ? Center(
                          child: Text(
                            allClasses.isEmpty
                                ? 'No classes in Realtime Database yet. Tap the cloud upload icon to seed your classes.'
                                : 'No classes scheduled for $today.',
                          ),
                        )
                      : ListView.builder(
                          itemCount: todaysClasses.length,
                          itemBuilder: (context, index) {
                            return ScheduleCard(schedule: todaysClasses[index]);
                          },
                        ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TimetableScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.calendar_view_week),
                    label: const Text('View Weekly Schedule'),
                  ),
                ),
                const SizedBox(height: 56),
              ],
            ),
          );
        },
      ),
    );
  }
}