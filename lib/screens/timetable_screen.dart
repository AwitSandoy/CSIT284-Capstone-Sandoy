import 'package:flutter/material.dart';
import '../models/class_schedule.dart';
import '../models/realtime_database_service.dart';
import 'class_form_screen.dart';

class TimetableScreen extends StatelessWidget {
  const TimetableScreen({super.key});

  static const List<String> _dayOrder = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  Future<void> _confirmDeleteClass(
    BuildContext context,
    RealtimeDatabaseService databaseService,
    ClassSchedule item,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Delete Schedule',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
        content: Text(
          'Are you sure you want to delete ${item.subjectCode} (${item.dayOfWeek})?',
          style: const TextStyle(fontFamily: 'Calibri'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'No',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
            ),
            child: const Text(
              'Yes',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await databaseService.deleteClass(item.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted ${item.subjectCode} from schedule.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final databaseService = RealtimeDatabaseService();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final baseSubtitleStyle = textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.normal,
        ) ??
        const TextStyle(fontWeight: FontWeight.normal);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weekly Timetable'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: colorScheme.outlineVariant,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ClassFormScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFD2DCB6),
              Color(0xFFD9D9D9),
              Color(0xFF24526C),
            ],
          ),
        ),
        child: StreamBuilder<List<ClassSchedule>>(
          stream: databaseService.getClassesStream(),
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
            final classes = List<ClassSchedule>.from(snapshot.data ?? []);
            if (classes.isEmpty) {
              return Center(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Text(
                    'No classes found in Realtime Database.',
                    style: textTheme.bodyMedium,
                  ),
                ),
              );
            }
            classes.sort((a, b) => _dayOrder
                .indexOf(a.dayOfWeek)
                .compareTo(_dayOrder.indexOf(b.dayOfWeek)));
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: classes.length,
              itemBuilder: (context, index) {
                final item = classes[index];
                return Card(
                  color: colorScheme.surface,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  child: ListTile(
                    titleAlignment: ListTileTitleAlignment.center,
                    leading: CircleAvatar(
                      backgroundColor: colorScheme.primaryContainer,
                      foregroundColor: colorScheme.onPrimaryContainer,
                      child: Text(
                        item.dayOfWeek.substring(0, 3).toUpperCase(),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    title: Text(
                      '${item.subjectCode} (${item.dayOfWeek})',
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    subtitle: RichText(
                      text: TextSpan(
                        style: baseSubtitleStyle,
                        children: [
                          TextSpan(text: '${item.subjectName}\n'),
                          TextSpan(text: '${item.startTime} - ${item.endTime} '),
                          const TextSpan(
                            text: 'at',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(text: ' ${item.room} '),
                          const TextSpan(
                            text: 'by',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(text: ' ${item.instructor}'),
                        ],
                      ),
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit Schedule',
                          iconSize: 32,
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.edit, color: colorScheme.primary),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ClassFormScreen(existingClass: item),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          tooltip: 'Delete Schedule',
                          iconSize: 32,
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.delete,
                            color: Color(0xFFD2DCB6),
                          ),
                          onPressed: () => _confirmDeleteClass(
                            context,
                            databaseService,
                            item,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}