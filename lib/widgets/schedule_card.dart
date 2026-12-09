import 'package:flutter/material.dart';
import '../models/class_schedule.dart';

class ScheduleCard extends StatelessWidget {
  final ClassSchedule schedule;

  const ScheduleCard({super.key, required this.schedule});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final baseSubtitleStyle = textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontFamily: 'Calibri',
          fontWeight: FontWeight.normal,
        ) ??
        const TextStyle(
          fontFamily: 'Calibri',
          fontWeight: FontWeight.normal,
        );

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
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          child: Text(
            schedule.dayOfWeek.substring(0, 3).toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        title: Text(
          '${schedule.subjectCode}: ${schedule.subjectName}',
          style: textTheme.titleMedium?.copyWith(
            color: colorScheme.onSurface,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.normal,
          ),
        ),
        subtitle: RichText(
          text: TextSpan(
            style: baseSubtitleStyle,
            children: [
              const TextSpan(
                text: 'Instructor: ',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              TextSpan(text: '${schedule.instructor}\n'),
              const TextSpan(
                text: 'Time: ',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              TextSpan(text: '${schedule.startTime} - ${schedule.endTime}\n'),
              const TextSpan(
                text: 'Room: ',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              TextSpan(text: schedule.room),
            ],
          ),
        ),
        isThreeLine: true,
      ),
    );
  }
}