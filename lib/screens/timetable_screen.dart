import 'package:flutter/material.dart';
import '../models/class_schedule.dart';
import '../models/realtime_database_service.dart';
import 'class_form_screen.dart';

class TimetableScreen extends StatelessWidget {
  const TimetableScreen({super.key});

  static const Color _oliveShadowColor = Color(0xFF5C6B32);
  static const Color _addButtonFillColor = Color(0xFFB8C694);
  static const Color _headerAzureColor = Color(0xFF24526C);
  static const Color _headerDividerBlue = Color(0xFFC8DCE8);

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
            child: const Text('No', style: TextStyle(fontFamily: 'Poppins')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
            ),
            child: const Text('Yes', style: TextStyle(fontFamily: 'Poppins')),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await databaseService.deleteClass(item.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted ${item.subjectCode} from schedule.')),
        );
      }
    }
  }

  Widget _buildHeaderBar(BuildContext context, TextTheme textTheme) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.pop(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CustomPaint(
                          size: const Size(44, 44),
                          painter: _GlovedHandBackPainter(
                            strokeColor: _headerAzureColor,
                            gloveColor: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Return to Home',
                          style: TextStyle(
                            fontFamily: 'Calibri',
                            fontSize: 15,
                            color: _headerAzureColor,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'Weekly Timetable',
                      textAlign: TextAlign.right,
                      style: textTheme.titleLarge?.copyWith(
                        fontSize: textTheme.titleLarge?.fontSize,
                        color: _headerAzureColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 2.5, thickness: 5, color: _headerDividerBlue),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final databaseService = RealtimeDatabaseService();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final baseSubtitleStyle =
        textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.normal,
        ) ??
        const TextStyle(fontWeight: FontWeight.normal);

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: _oliveShadowColor,
              offset: Offset(0, 5),
              blurRadius: 0,
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    const ClassFormScreen(returnLabel: 'Return to Timetable'),
              ),
            );
          },
          backgroundColor: _addButtonFillColor,
          foregroundColor: _oliveShadowColor,
          elevation: 0,
          focusElevation: 0,
          hoverElevation: 0,
          highlightElevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.add, size: 38, color: _oliveShadowColor),
        ),
      ),
      body: Column(
        children: [
          SafeArea(bottom: false, child: _buildHeaderBar(context, textTheme)),
          Expanded(
            child: Container(
              width: double.infinity,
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
                      child: CircularProgressIndicator(
                        color: colorScheme.primary,
                      ),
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
                  classes.sort(
                    (a, b) => _dayOrder
                        .indexOf(a.dayOfWeek)
                        .compareTo(_dayOrder.indexOf(b.dayOfWeek)),
                  );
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
                                TextSpan(
                                  text: '${item.startTime} - ${item.endTime} ',
                                ),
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
                                icon: Icon(
                                  Icons.edit,
                                  color: colorScheme.primary,
                                ),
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
          ),
        ],
      ),
    );
  }
}

class _GlovedHandBackPainter extends CustomPainter {
  final Color strokeColor;
  final Color gloveColor;

  const _GlovedHandBackPainter({
    required this.strokeColor,
    required this.gloveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = gloveColor
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final handPath = Path()
      ..moveTo(w * 0.54, h * 0.36)
      ..lineTo(w * 0.14, h * 0.36)
      ..quadraticBezierTo(w * 0.06, h * 0.36, w * 0.06, h * 0.43)
      ..quadraticBezierTo(w * 0.06, h * 0.50, w * 0.14, h * 0.50)
      ..lineTo(w * 0.44, h * 0.50)
      ..quadraticBezierTo(w * 0.38, h * 0.50, w * 0.38, h * 0.565)
      ..quadraticBezierTo(w * 0.38, h * 0.62, w * 0.45, h * 0.62)
      ..quadraticBezierTo(w * 0.40, h * 0.62, w * 0.40, h * 0.68)
      ..quadraticBezierTo(w * 0.40, h * 0.735, w * 0.47, h * 0.735)
      ..quadraticBezierTo(w * 0.43, h * 0.735, w * 0.43, h * 0.785)
      ..quadraticBezierTo(w * 0.43, h * 0.835, w * 0.50, h * 0.835)
      ..lineTo(w * 0.74, h * 0.82)
      ..quadraticBezierTo(w * 0.80, h * 0.70, w * 0.76, h * 0.38)
      ..close();

    final thumbPath = Path()
      ..moveTo(w * 0.50, h * 0.52)
      ..quadraticBezierTo(w * 0.43, h * 0.55, w * 0.46, h * 0.61)
      ..quadraticBezierTo(w * 0.52, h * 0.63, w * 0.60, h * 0.57);

    final cuffRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.74, h * 0.34, w * 0.18, h * 0.50),
      Radius.circular(w * 0.04),
    );

    canvas.drawPath(handPath, fillPaint);
    canvas.drawPath(handPath, outlinePaint);
    canvas.drawPath(thumbPath, outlinePaint);

    canvas.drawLine(
      Offset(w * 0.45, h * 0.62),
      Offset(w * 0.62, h * 0.61),
      outlinePaint,
    );
    canvas.drawLine(
      Offset(w * 0.47, h * 0.735),
      Offset(w * 0.63, h * 0.72),
      outlinePaint,
    );

    canvas.drawRRect(cuffRect, fillPaint);
    canvas.drawRRect(cuffRect, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant _GlovedHandBackPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.gloveColor != gloveColor;
}
