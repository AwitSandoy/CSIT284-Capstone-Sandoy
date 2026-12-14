import 'package:flutter/material.dart';
import '../models/class_schedule.dart';

class ScheduleCard extends StatelessWidget {
  final ClassSchedule schedule;
  final bool showDayBadge;
  final bool showDecorativeCircles;

  static const Color _dropdownTextGray = Color.fromARGB(255, 143, 143, 143);

  // Display character limits matching TimetableScreen so card height never changes
  static const int _maxSubjectHeaderChars = 50;
  static const int _maxInstructorChars = 24;
  static const int _maxRoomChars = 14;

  const ScheduleCard({
    super.key,
    required this.schedule,
    this.showDayBadge = true,
    this.showDecorativeCircles = false,
  });

  String _truncateWithEllipsis(String value, int maxChars) {
    final trimmed = value.trim();
    if (trimmed.length <= maxChars) {
      return trimmed;
    }
    return '${trimmed.substring(0, maxChars)}...';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final baseDetailStyle = textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontFamily: 'Calibri',
          fontWeight: FontWeight.normal,
        ) ??
        TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontFamily: 'Calibri',
          fontWeight: FontWeight.normal,
        );

    final formattedSubjectHeader = _truncateWithEllipsis(
      '${schedule.subjectCode}: ${schedule.subjectName}',
      _maxSubjectHeaderChars,
    );
    final formattedInstructor = _truncateWithEllipsis(
      schedule.instructor,
      _maxInstructorChars,
    );
    final formattedRoom = _truncateWithEllipsis(
      schedule.room,
      _maxRoomChars,
    );

    final cardContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showDayBadge) ...[
            CircleAvatar(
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
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formattedSubjectHeader,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: textTheme.titleMedium?.copyWith(
                    color: _dropdownTextGray,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                RichText(
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  text: TextSpan(
                    style: baseDetailStyle,
                    children: [
                      const TextSpan(
                        text: 'Instructor: ',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: formattedInstructor),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: RichText(
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        text: TextSpan(
                          style: baseDetailStyle,
                          children: [
                            const TextSpan(
                              text: 'Time: ',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            TextSpan(
                              text:
                                  '${schedule.startTime} - ${schedule.endTime}',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    RichText(
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                      text: TextSpan(
                        style: baseDetailStyle,
                        children: [
                          const TextSpan(
                            text: 'Room: ',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(text: formattedRoom),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: showDecorativeCircles
            ? Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _CardCornerCirclesPainter(
                        topRightColor:
                            colorScheme.primaryContainer.withValues(alpha: 0.35),
                        bottomLeftColor:
                            _dropdownTextGray.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                  cardContent,
                ],
              )
            : cardContent,
      ),
    );
  }
}

class _CardCornerCirclesPainter extends CustomPainter {
  final Color topRightColor;
  final Color bottomLeftColor;

  const _CardCornerCirclesPainter({
    required this.topRightColor,
    required this.bottomLeftColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final topRightPaint = Paint()
      ..color = topRightColor
      ..style = PaintingStyle.fill;

    final bottomLeftPaint = Paint()
      ..color = bottomLeftColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.78, -12),
      size.height * 1.15,
      topRightPaint,
    );

    canvas.drawCircle(
      Offset(size.width * 0.14, size.height + 36),
      size.height * 1.05,
      bottomLeftPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CardCornerCirclesPainter oldDelegate) {
    return oldDelegate.topRightColor != topRightColor ||
        oldDelegate.bottomLeftColor != bottomLeftColor;
  }
}