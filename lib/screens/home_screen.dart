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
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          icon: Icon(Icons.notifications_active, color: colorScheme.primary),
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
              style: TextButton.styleFrom(
                foregroundColor: colorScheme.primary,
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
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
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Classes Scheduled for Today ($today)'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: colorScheme.outlineVariant,
          ),
        ),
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
      body: StreamBuilder<List<ClassSchedule>>(
        stream: _classesStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: colorScheme.primary),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                style: textTheme.bodyMedium,
              ),
            );
          }
          final allClasses = snapshot.data ?? [];
          final todaysClasses =
              allClasses.where((c) => c.dayOfWeek == today).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (todaysClasses.isNotEmpty)
                        Card(
                          color: colorScheme.primaryContainer,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.alarm,
                                  size: 48,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      'Next Reminder: ${todaysClasses.first.subjectCode} at ${todaysClasses.first.startTime}',
                                      textAlign: TextAlign.center,
                                      style: textTheme.titleMedium?.copyWith(
                                        color: colorScheme.onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: todaysClasses.isEmpty
                            ? Center(
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: Text(
                                    allClasses.isEmpty
                                        ? 'No classes in Realtime Database yet. Tap the cloud upload icon to seed your classes.'
                                        : 'No classes scheduled for $today.',
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodyMedium,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.only(bottom: 12),
                                itemCount: todaysClasses.length,
                                itemBuilder: (context, index) {
                                  return ScheduleCard(
                                    schedule: todaysClasses[index],
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0xFF24526C),
                      Color(0xFFD9D9D9),
                      Color(0xFFD2DCB6),
                    ],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  border: Border(
                    top: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFF4B83A3),
                              offset: Offset(0, 5),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: SizedBox(
                          height: 50,
                          child: FilledButton.tonalIcon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const TimetableScreen(),
                                ),
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              elevation: 0,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            icon: const Icon(Icons.calendar_view_week),
                            label: const Text(
                              'View Weekly Schedule',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF5C6B32),
                            offset: Offset(0, 5),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ClassFormScreen(),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFB8C694),
                            foregroundColor: colorScheme.onPrimaryContainer,
                            elevation: 0,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Class Schedule'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}