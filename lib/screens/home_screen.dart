import 'dart:async';
import 'dart:math';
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
  static const Color _oliveShadowColor = Color(0xFF5C6B32);
  static const Color _azureLabelColor = Color(0xFF24526C);
  static const Color _specialGrayColor = Color(0xFFCACCC7);
  static const Color _darkOptionGrayColor = Color(0xFF2B2B2B);
  static const double _selectedDayFontSize = 18.0;

  static const List<String> _sundayQuoteAssets = [
    'assets/NelsonMandela_quote_1.png',
    'assets/NelsonMandela_quote_2.png',
    'assets/NelsonMandela_quote_3.png',
    'assets/NelsonMandela_quote_4.png',
  ];

  static const List<String> _daysOfWeek = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  final RealtimeDatabaseService _databaseService = RealtimeDatabaseService();
  final Random _random = Random();
  late final Stream<List<ClassSchedule>> _classesStream;
  StreamSubscription<List<ClassSchedule>>? _classesSubscription;
  List<ClassSchedule> _latestClasses = [];

  final LayerLink _dropdownLayerLink = LayerLink();
  final GlobalKey _dropdownFieldKey = GlobalKey();
  OverlayEntry? _dropdownOverlayEntry;
  bool _isDropdownOpen = false;

  late String _selectedDay;
  late String _activeSundayAsset;
  Timer? _reminderTimer;
  final Set<String> _notifiedClassKeys = {};

  @override
  void initState() {
    super.initState();
    _selectedDay = _getCurrentDayName();
    _activeSundayAsset = _pickRandomSundayAsset();
    _classesStream = _databaseService.getClassesStream();
    _classesSubscription = _classesStream.listen((classes) {
      _latestClasses = classes;
      _checkUpcomingClasses();
    });
    _startReminderWatcher();
  }

  @override
  void dispose() {
    _removeDropdownOverlay(notifyState: false);
    _reminderTimer?.cancel();
    _classesSubscription?.cancel();
    super.dispose();
  }

  String _pickRandomSundayAsset({String? excludeAsset}) {
    final candidates = _sundayQuoteAssets
        .where((asset) => asset != excludeAsset)
        .toList();
    final pool = candidates.isNotEmpty ? candidates : _sundayQuoteAssets;
    return pool[_random.nextInt(pool.length)];
  }

  void _startReminderWatcher() {
    _checkUpcomingClasses();
    _reminderTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      final isSundayNow = DateTime.now().weekday == DateTime.sunday;
      setState(() {
        if (isSundayNow) {
          _activeSundayAsset = _pickRandomSundayAsset(
            excludeAsset: _activeSundayAsset,
          );
        }
      });
      _checkUpcomingClasses();
    });
  }

  String _getCurrentDayName() {
    return _daysOfWeek[DateTime.now().weekday - 1];
  }

  DateTime? _parseTodayTime(String formatted, DateTime now) {
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(formatted.trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  ClassSchedule? _getNextUpcomingClass(
    List<ClassSchedule> todaysClasses,
    DateTime now,
  ) {
    final upcoming = <({ClassSchedule schedule, DateTime startDt})>[];
    for (final item in todaysClasses) {
      final startDt = _parseTodayTime(item.startTime, now);
      if (startDt != null && startDt.isAfter(now)) {
        upcoming.add((schedule: item, startDt: startDt));
      }
    }
    if (upcoming.isEmpty) return null;
    upcoming.sort((a, b) => a.startDt.compareTo(b.startDt));
    return upcoming.first.schedule;
  }

  String _formatCountdownRemaining(ClassSchedule item, DateTime now) {
    final startDt = _parseTodayTime(item.startTime, now);
    if (startDt == null) {
      return 'a few minutes';
    }
    final remaining = startDt.difference(now);
    if (remaining.isNegative || remaining.inSeconds <= 0) {
      return '0 minutes';
    }
    final totalMinutes = (remaining.inSeconds + 59) ~/ 60;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    final hourLabel = hours == 1 ? '1 hour' : '$hours hours';
    final minuteLabel = minutes == 1 ? '1 minute' : '$minutes minutes';
    if (hours > 0 && minutes > 0) {
      return '$hourLabel and $minuteLabel';
    }
    if (hours > 0) {
      return hourLabel;
    }
    return minuteLabel;
  }

  String _formatReminderSubjectCode(String code) {
    final trimmed = code.trim();
    if (trimmed.length <= 14) {
      return trimmed;
    }
    return '${trimmed.substring(0, 14)}...';
  }

  Widget _buildNextReminderRichText(
    ClassSchedule item,
    DateTime now,
    TextStyle? baseStyle,
  ) {
    final timeLeft = _formatCountdownRemaining(item, now);
    final subjectLabel = _formatReminderSubjectCode(item.subjectCode);
    final normalStyle = (baseStyle ?? const TextStyle()).copyWith(
      fontFamily: 'Poppins',
      fontSize: 15,
      color: Colors.white,
      fontWeight: FontWeight.normal,
      height: 1.25,
    );
    final boldStyle = normalStyle.copyWith(fontWeight: FontWeight.bold);
    return RichText(
      textAlign: TextAlign.center,
      maxLines: 2,
      softWrap: true,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: normalStyle,
        children: [
          const TextSpan(text: 'Upcoming '),
          TextSpan(text: subjectLabel, style: boldStyle),
          const TextSpan(text: ' class at '),
          TextSpan(text: item.startTime, style: boldStyle),
          const TextSpan(text: ',\nin just '),
          TextSpan(text: timeLeft, style: boldStyle),
          const TextSpan(text: ' left'),
        ],
      ),
    );
  }

  void _checkUpcomingClasses() {
    if (!mounted) return;
    final now = DateTime.now();
    final todayName = _getCurrentDayName();
    for (final item in _latestClasses) {
      if (item.dayOfWeek != todayName) continue;
      final startDt = _parseTodayTime(item.startTime, now);
      if (startDt == null) continue;
      final diffSeconds = startDt.difference(now).inSeconds;
      final alertKey = '${item.id}_${item.startTime}';
      if (diffSeconds > 0 &&
          diffSeconds <= 600 &&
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

  Future<void> _handleSeedDummyData(BuildContext context) async {
    try {
      await _databaseService.seedDummyData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seeded classes to Realtime Database.')),
        );
      }
    } catch (e) {
      debugPrint('Seed error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to seed classes: $e')));
      }
    }
  }

  void _toggleDropdown(String currentToday) {
    if (_isDropdownOpen) {
      _removeDropdownOverlay();
    } else {
      _openDropdownOverlay(currentToday);
    }
  }

  void _removeDropdownOverlay({bool notifyState = true}) {
    _dropdownOverlayEntry?.remove();
    _dropdownOverlayEntry = null;
    if (notifyState && mounted) {
      setState(() {
        _isDropdownOpen = false;
      });
    } else {
      _isDropdownOpen = false;
    }
  }

  void _openDropdownOverlay(String currentToday) {
    final renderBox =
        _dropdownFieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final fieldSize = renderBox.size;
    _dropdownOverlayEntry = OverlayEntry(
      builder: (overlayContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _removeDropdownOverlay,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _dropdownLayerLink,
              showWhenUnlinked: false,
              offset: Offset(0, fieldSize.height + 6),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: fieldSize.width,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _specialGrayColor, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                        color: _specialGrayColor,
                        offset: Offset(0, 5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: _daysOfWeek.map((day) {
                        final isToday = day == currentToday;
                        final isSelected = day == _selectedDay;
                        return InkWell(
                          onTap: () {
                            setState(() {
                              _selectedDay = day;
                              if (day == 'Sunday') {
                                _activeSundayAsset = _pickRandomSundayAsset(
                                  excludeAsset: _activeSundayAsset,
                                );
                              }
                            });
                            _removeDropdownOverlay();
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            color: isSelected
                                ? const Color(0xFFE6E7E4)
                                : Colors.white,
                            child: Center(
                              child: Text(
                                isToday ? '$day (current day)' : day,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 15,
                                  fontWeight: isToday
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: _darkOptionGrayColor,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    Overlay.of(context).insert(_dropdownOverlayEntry!);
    setState(() {
      _isDropdownOpen = true;
    });
  }

  Widget _buildSampleSeedPrompt(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 32),
          child: IconButton(
            tooltip: 'Seed Dummy Classes to Realtime Database',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: const Icon(
              Icons.cloud_upload,
              size: 48,
              color: _specialGrayColor,
            ),
            onPressed: () => _handleSeedDummyData(context),
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 25),
            child: GestureDetector(
              onTap: () => _handleSeedDummyData(context),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 7, 14, 13),
                decoration: const ShapeDecoration(
                  color: Color(0xFFF4F5F2),
                  shape: _SpeechBubbleShapeBorder(
                    borderColor: _specialGrayColor,
                    borderWidth: 1.5,
                    cornerRadius: 12,
                    tailWidth: 10,
                    tailHeight: 7,
                    tailOffsetX: 10,
                  ),
                ),
                child: const Text(
                  'Try with sample schedules?',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                    color: _azureLabelColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDaySelector(String currentToday) {
    return CompositedTransformTarget(
      link: _dropdownLayerLink,
      child: GestureDetector(
        onTap: () => _toggleDropdown(currentToday),
        child: InputDecorator(
          key: _dropdownFieldKey,
          decoration: InputDecoration(
            labelText: 'Classes Scheduled for Today:',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelStyle: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: _selectedDayFontSize * 0.99,
              fontWeight: FontWeight.w400,
              color: Color.fromARGB(255, 171, 172, 169),
            ),
            filled: false,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: _specialGrayColor,
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: _specialGrayColor,
                width: 1.5,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Center(
                  child: Text(
                    _selectedDay,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: _selectedDayFontSize,
                      fontWeight: FontWeight.w600,
                      color: Color.fromARGB(255, 143, 143, 143),
                    ),
                  ),
                ),
              ),
              Icon(
                _isDropdownOpen ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                size: 44,
                color: _specialGrayColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isSundayView =
        now.weekday == DateTime.sunday || _selectedDay == 'Sunday';
    final isSundaySelected = _selectedDay == 'Sunday';
    final today = _getCurrentDayName();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 96,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: LayoutBuilder(
          builder: (context, constraints) {
            final dropdownWidth = ((constraints.maxWidth - 12) * 0.50).clamp(
              145.0,
              constraints.maxWidth * 0.55,
            );

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _buildSampleSeedPrompt(context),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: SizedBox(
                    width: dropdownWidth,
                    child: _buildDaySelector(today),
                  ),
                ),
              ],
            );
          },
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(10.5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Divider(height: 5, thickness: 5, color: _specialGrayColor),
              SizedBox(height: 4),
              Divider(height: 1.5, thickness: 1.5, color: _specialGrayColor),
            ],
          ),
        ),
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
          final selectedDayClasses = allClasses
              .where((c) => c.dayOfWeek == _selectedDay)
              .toList();
          final todaysClasses = allClasses
              .where((c) => c.dayOfWeek == today)
              .toList();
          final nextUpcomingClass = _getNextUpcomingClass(todaysClasses, now);

          return Stack(
            fit: StackFit.expand,
            children: [
              if (isSundayView)
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xFF0B0A08),
                    child: Center(
                      child: Image.asset(
                        _activeSundayAsset,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const ColoredBox(color: Colors.white);
                        },
                      ),
                    ),
                  ),
                )
              else
                const Positioned.fill(child: ColoredBox(color: Colors.white)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (nextUpcomingClass != null && !isSundaySelected)
                            Card(
                              color: const Color.fromARGB(255, 143, 143, 143),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: SizedBox(
                                  height: 56,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      const Align(
                                        alignment: Alignment.centerLeft,
                                        child: Icon(
                                          Icons.alarm,
                                          size: 46,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 44,
                                        ),
                                        child: _buildNextReminderRichText(
                                          nextUpcomingClass,
                                          now,
                                          textTheme.titleMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          if (nextUpcomingClass != null && !isSundaySelected)
                            const SizedBox(height: 12),
                          Expanded(
                            child: selectedDayClasses.isEmpty
                                ? Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        bottom: isSundaySelected ? 24 : 16,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color:
                                              colorScheme.surfaceContainerLow,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: colorScheme.outlineVariant,
                                          ),
                                        ),
                                        child: Text(
                                          allClasses.isEmpty
                                              ? 'No classes in Realtime Database yet. Tap the cloud upload icon to seed your classes.'
                                              : 'No classes scheduled for $_selectedDay.',
                                          textAlign: TextAlign.center,
                                          style: textTheme.bodyMedium,
                                        ),
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    itemCount: selectedDayClasses.length,
                                    itemBuilder: (context, index) {
                                      return ScheduleCard(
                                        schedule: selectedDayClasses[index],
                                        showDayBadge: false,
                                        showDecorativeCircles: true,
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isSundaySelected)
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
                                    _removeDropdownOverlay();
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
                                  icon: const Icon(
                                    Icons.calendar_view_week,
                                    size: 38,
                                  ),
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
                                  color: _oliveShadowColor,
                                  offset: Offset(0, 5),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: SizedBox(
                              height: 50,
                              child: FilledButton.icon(
                                onPressed: () {
                                  _removeDropdownOverlay();
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const ClassFormScreen(),
                                    ),
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFB8C694),
                                  foregroundColor: _oliveShadowColor,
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
                                icon: const Icon(Icons.add, size: 38),
                                label: const Text('Add Class Schedule'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SpeechBubbleShapeBorder extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final double cornerRadius;
  final double tailWidth;
  final double tailHeight;
  final double tailOffsetX;

  const _SpeechBubbleShapeBorder({
    required this.borderColor,
    this.borderWidth = 1.5,
    this.cornerRadius = 12,
    this.tailWidth = 10,
    this.tailHeight = 7,
    this.tailOffsetX = 16,
  });

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.only(bottom: tailHeight);

  Path _buildPath(Rect rect) {
    final inset = borderWidth / 2;
    final bodyRect = Rect.fromLTRB(
      rect.left + inset,
      rect.top + inset,
      rect.right - inset,
      rect.bottom - tailHeight - inset,
    );
    final r = cornerRadius.clamp(
      0.0,
      (bodyRect.width < bodyRect.height ? bodyRect.width : bodyRect.height) / 2,
    );
    final tailStartX = (bodyRect.left + tailOffsetX).clamp(
      bodyRect.left + r,
      bodyRect.right - r - tailWidth,
    );
    final tailTipX = tailStartX - (tailWidth * 0.25);
    final tailEndX = tailStartX + tailWidth;
    final tailTipY = (bodyRect.bottom + tailHeight).clamp(
      bodyRect.bottom,
      rect.bottom - inset,
    );
    final path = Path()
      ..moveTo(bodyRect.left + r, bodyRect.top)
      ..lineTo(bodyRect.right - r, bodyRect.top)
      ..quadraticBezierTo(
        bodyRect.right,
        bodyRect.top,
        bodyRect.right,
        bodyRect.top + r,
      )
      ..lineTo(bodyRect.right, bodyRect.bottom - r)
      ..quadraticBezierTo(
        bodyRect.right,
        bodyRect.bottom,
        bodyRect.right - r,
        bodyRect.bottom,
      )
      ..lineTo(tailEndX, bodyRect.bottom)
      ..quadraticBezierTo(
        tailStartX + (tailWidth * 0.55),
        tailTipY - (tailHeight * 0.15),
        tailTipX,
        tailTipY,
      )
      ..quadraticBezierTo(
        tailStartX + (tailWidth * 0.05),
        bodyRect.bottom + (tailHeight * 0.35),
        tailStartX,
        bodyRect.bottom,
      )
      ..lineTo(bodyRect.left + r, bodyRect.bottom)
      ..quadraticBezierTo(
        bodyRect.left,
        bodyRect.bottom,
        bodyRect.left,
        bodyRect.bottom - r,
      )
      ..lineTo(bodyRect.left, bodyRect.top + r)
      ..quadraticBezierTo(
        bodyRect.left,
        bodyRect.top,
        bodyRect.left + r,
        bodyRect.top,
      )
      ..close();
    return path;
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (borderWidth <= 0) return;
    final paint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(_buildPath(rect), paint);
  }

  @override
  ShapeBorder scale(double t) => _SpeechBubbleShapeBorder(
    borderColor: borderColor,
    borderWidth: borderWidth * t,
    cornerRadius: cornerRadius * t,
    tailWidth: tailWidth * t,
    tailHeight: tailHeight * t,
    tailOffsetX: tailOffsetX * t,
  );
}
