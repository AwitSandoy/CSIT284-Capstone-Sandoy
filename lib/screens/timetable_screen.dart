import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import '../models/class_schedule.dart';
import '../models/realtime_database_service.dart';
import 'class_form_screen.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  static const Color _oliveShadowColor = Color(0xFF5C6B32);
  static const Color _addButtonFillColor = Color(0xFFB8C694);
  static const Color _headerAzureColor = Color(0xFF24526C);
  static const Color _filterButtonShadowColor = Color(0xFF132F40);
  static const Color _headerDividerBlue = Color(0xFFC8DCE8);
  static const Color _editIconShadowColor = Color(0xFF7B9EB2);

  // Dark Teal Orientation button palette (dark main + darker unblurred shadow, light icon)
  static const Color _orientationTealMainColor = Color(0xFF115E59);
  static const Color _orientationTealShadowColor = Color(0xFF042F2E);
  static const Color _orientationTealLightIconColor = Color(0xFFCCFBF1);

  // Matches the Home screen Reminder card darkish-gray & Schedule card cut-off circle light-gray
  static const Color _darkGrayColor = Color.fromARGB(255, 143, 143, 143);
  static const Color _lightGrayColor = Color(0xFFCACCC7);

  static const int _maxInstructorChars = 24;
  static const int _maxRoomChars = 14;

  static const List<String> _dayOrder = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  // Base special 3 colors for HSL lightness/saturation variants in landscape schedule blocks
  static const List<Color> _specialBaseColors = [
    _headerAzureColor,
    _addButtonFillColor,
    _darkGrayColor,
  ];

  final RealtimeDatabaseService _databaseService = RealtimeDatabaseService();
  final LayerLink _filterDropdownLink = LayerLink();
  final GlobalKey _filterButtonKey = GlobalKey();
  final ScrollController _portraitScrollController = ScrollController();
  OverlayEntry? _filterDropdownEntry;
  bool _isFilterDropdownOpen = false;
  late final Set<String> _selectedFilterDays;
  Set<String>? _savedPortraitFilterDays;

  bool _isSelectionMode = false;
  final Set<String> _selectedIds = {};
  bool _isLandscapeMode = false;
  final TransformationController _timetableZoomController =
      TransformationController();

  @override
  void initState() {
    super.initState();
    _selectedFilterDays = {_getDefaultFilterDay()};
  }

  @override
  void dispose() {
    _removeFilterDropdownOverlay(notifyState: false);
    _portraitScrollController.dispose();
    _timetableZoomController.dispose();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  Future<void> _toggleLandscapeOrientation() async {
    _removeFilterDropdownOverlay(notifyState: false);
    if (_isSelectionMode) {
      _exitSelectionMode();
    }
    final nextLandscape = !_isLandscapeMode;
    if (nextLandscape) {
      _savedPortraitFilterDays = Set<String>.from(_selectedFilterDays);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      _selectedFilterDays
        ..clear()
        ..addAll(_dayOrder);
      _timetableZoomController.value = Matrix4.identity();
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      if (_savedPortraitFilterDays != null &&
          _savedPortraitFilterDays!.isNotEmpty) {
        _selectedFilterDays
          ..clear()
          ..addAll(_savedPortraitFilterDays!);
        _savedPortraitFilterDays = null;
      }
    }
    if (!mounted) return;
    setState(() {
      _isLandscapeMode = nextLandscape;
    });
  }

  Future<void> _handleExitTimetable() async {
    _removeFilterDropdownOverlay(notifyState: false);
    if (_isLandscapeMode) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  String _truncateWithEllipsis(String value, int maxChars) {
    final trimmed = value.trim();
    if (trimmed.length <= maxChars) {
      return trimmed;
    }
    return '${trimmed.substring(0, maxChars)}...';
  }

  String _getDefaultFilterDay() {
    const allWeekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final todayName = allWeekdays[DateTime.now().weekday - 1];
    if (_dayOrder.contains(todayName)) {
      return todayName;
    }
    return 'Monday';
  }

  void _toggleFilterDropdown() {
    if (_isFilterDropdownOpen) {
      _removeFilterDropdownOverlay();
    } else {
      _openFilterDropdownOverlay();
    }
  }

  void _removeFilterDropdownOverlay({bool notifyState = true}) {
    _filterDropdownEntry?.remove();
    _filterDropdownEntry = null;
    if (notifyState && mounted) {
      setState(() {
        _isFilterDropdownOpen = false;
      });
    } else {
      _isFilterDropdownOpen = false;
    }
  }

  void _toggleFilterDay(String day) {
    setState(() {
      if (_selectedFilterDays.contains(day)) {
        if (_selectedFilterDays.length > 1) {
          _selectedFilterDays.remove(day);
        }
      } else {
        _selectedFilterDays.add(day);
      }
      _selectedIds.clear();
    });
    _filterDropdownEntry?.markNeedsBuild();
  }

  void _selectAllFilterDays() {
    setState(() {
      _selectedFilterDays
        ..clear()
        ..addAll(_dayOrder);
      _selectedIds.clear();
    });
    _filterDropdownEntry?.markNeedsBuild();
  }

  void _resetFilterToToday() {
    final defaultDay = _getDefaultFilterDay();
    setState(() {
      _selectedFilterDays
        ..clear()
        ..add(defaultDay);
      _selectedIds.clear();
    });
    _filterDropdownEntry?.markNeedsBuild();
  }

  void _openFilterDropdownOverlay() {
    final renderBox =
        _filterButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    const double menuWidth = 190.0;
    const double horizontalGap = 12.0;
    final buttonTopGlobal = renderBox.localToGlobal(Offset.zero).dy;
    final mediaQuery = MediaQuery.of(context);
    final topSafeLimit = mediaQuery.padding.top + 8.0;
    const estimatedMenuHeight = 345.0;
    final desiredUpwardShift = _isLandscapeMode ? 12.0 : 130.0;
    final maxAllowedUpwardShift =
        (buttonTopGlobal - estimatedMenuHeight - topSafeLimit)
            .clamp(0.0, desiredUpwardShift);
    final upwardShift =
        _isLandscapeMode ? maxAllowedUpwardShift : desiredUpwardShift;
    _filterDropdownEntry = OverlayEntry(
      builder: (overlayContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _removeFilterDropdownOverlay,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _filterDropdownLink,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomLeft,
              followerAnchor: Alignment.bottomRight,
              offset: Offset(-horizontalGap, upwardShift),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: menuWidth,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _headerAzureColor,
                      width: 1.5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: _headerAzureColor,
                        offset: Offset(0, 5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14.5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Builder(
                          builder: (context) {
                            final isAllSelected =
                                _dayOrder.every(_selectedFilterDays.contains);
                            return InkWell(
                              onTap: isAllSelected
                                  ? null
                                  : _selectAllFilterDays,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                color: Colors.white,
                                child: Text(
                                  'Select All',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: isAllSelected
                                        ? _headerAzureColor.withValues(
                                            alpha: 0.45,
                                          )
                                        : _headerAzureColor,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        const Divider(
                          height: 1,
                          thickness: 1.5,
                          color: _headerDividerBlue,
                        ),
                        Builder(
                          builder: (context) {
                            final defaultDay = _getDefaultFilterDay();
                            final isAlreadyDefault =
                                _selectedFilterDays.length == 1 &&
                                _selectedFilterDays.contains(defaultDay);
                            return InkWell(
                              onTap: isAlreadyDefault
                                  ? null
                                  : _resetFilterToToday,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                color: Colors.white,
                                child: Text(
                                  'Clear Selection',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: isAlreadyDefault
                                        ? _headerAzureColor.withValues(
                                            alpha: 0.45,
                                          )
                                        : _headerAzureColor,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        const Divider(
                          height: 1,
                          thickness: 1.5,
                          color: _headerDividerBlue,
                        ),
                        ..._dayOrder.map((day) {
                          final isSelected = _selectedFilterDays.contains(day);
                          return InkWell(
                            onTap: () => _toggleFilterDay(day),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              color: isSelected
                                  ? const Color(0xFFE4EFF6)
                                  : Colors.white,
                              child: Row(
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? _headerAzureColor
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: _headerAzureColor,
                                        width: 1.8,
                                      ),
                                    ),
                                    child: isSelected
                                        ? const Icon(
                                            Icons.check,
                                            size: 15,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      day,
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 14,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: _headerAzureColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    Overlay.of(context).insert(_filterDropdownEntry!);
    setState(() {
      _isFilterDropdownOpen = true;
    });
  }

  void _enterSelectionMode() {
    _removeFilterDropdownOverlay();
    setState(() {
      _isSelectionMode = true;
      _selectedIds.clear();
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  Future<void> _confirmDeleteSelected(List<ClassSchedule> allClasses) async {
    final selectedClasses =
        allClasses.where((c) => _selectedIds.contains(c.id)).toList();
    if (selectedClasses.isEmpty) return;
    final colorScheme = Theme.of(context).colorScheme;
    final String promptText = selectedClasses.length == 1
        ? 'Are you sure you want to delete ${selectedClasses.first.subjectCode} (${selectedClasses.first.dayOfWeek})?'
        : 'Are you sure you want to delete these ${selectedClasses.length} selected class schedules?';
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Delete Schedule',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
        content: Text(
          promptText,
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
      for (final item in selectedClasses) {
        await _databaseService.deleteClass(item.id);
      }
      if (!mounted) return;
      final deletedCount = selectedClasses.length;
      final deletedLabel = deletedCount == 1
          ? 'Deleted ${selectedClasses.first.subjectCode} from schedule.'
          : 'Deleted $deletedCount schedules from timetable.';
      _exitSelectionMode();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(deletedLabel)),
      );
    }
  }

  int? _parseMinutesFromMidnight(String formatted) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(formatted.trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return hour * 60 + minute;
  }

  String _formatHourAxisLabel(int hour24) {
    final normalized = hour24 % 24;
    if (normalized == 0) return '12 AM';
    if (normalized < 12) return '$normalized AM';
    if (normalized == 12) return '12 PM';
    return '${normalized - 12} PM';
  }

  String _formatShortDayHeader(String day) {
    if (day.length <= 3) return day.toUpperCase();
    return day.substring(0, 3).toUpperCase();
  }

  double _computeFittedFontSize({
    required String text,
    required double maxWidth,
    required double maxHeight,
    required FontWeight fontWeight,
    required double preferredSize,
    double minSize = 3.0,
  }) {
    if (maxWidth <= 0 || maxHeight <= 0 || text.isEmpty) return minSize;
    double currentSize = preferredSize;
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      maxLines: 1,
    );
    while (currentSize > minSize) {
      painter.text = TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: currentSize,
          fontWeight: fontWeight,
        ),
      );
      painter.layout(maxWidth: double.infinity);
      if (painter.width <= maxWidth && painter.height <= maxHeight) {
        return currentSize;
      }
      currentSize = (currentSize - 0.5).clamp(minSize, preferredSize);
      if (currentSize == minSize) break;
    }
    return minSize;
  }

  ({
    Color cardFill,
    Color headerFill,
    Color borderColor,
    Color textColor,
  }) _getScheduleBlockPalette(ClassSchedule item) {
    final key = item.subjectCode.trim().isNotEmpty
        ? item.subjectCode.trim().toUpperCase()
        : item.id;
    final hash =
        key.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7fffffff);
    final baseColor = _specialBaseColors[hash % _specialBaseColors.length];
    final hsl = HSLColor.fromColor(baseColor);
    final variantIndex = (hash ~/ _specialBaseColors.length) % 3;
    const lightnessSteps = [0.87, 0.82, 0.91];
    const saturationFactors = [0.85, 1.05, 0.65];
    final isNeutralGray = hsl.saturation < 0.05;
    final bodyLightness = lightnessSteps[variantIndex];
    final headerLightness = (bodyLightness - 0.09).clamp(0.68, 0.86);
    final borderLightness = (bodyLightness - 0.16).clamp(0.55, 0.80);
    final adjustedSaturation = isNeutralGray
        ? 0.0
        : (hsl.saturation * saturationFactors[variantIndex]).clamp(0.18, 0.72);
    final cardFill = hsl
        .withSaturation(adjustedSaturation)
        .withLightness(bodyLightness)
        .toColor();
    final headerFill = hsl
        .withSaturation((adjustedSaturation * 1.1).clamp(0.0, 0.78))
        .withLightness(headerLightness)
        .toColor();
    final borderColor = hsl
        .withSaturation(adjustedSaturation)
        .withLightness(borderLightness)
        .toColor();
    final textColor = hsl
        .withSaturation(
          isNeutralGray ? 0.0 : (hsl.saturation * 0.95).clamp(0.25, 0.75),
        )
        .withLightness(0.23)
        .toColor();
    return (
      cardFill: cardFill,
      headerFill: headerFill,
      borderColor: borderColor,
      textColor: textColor,
    );
  }

  Widget _buildHeaderBar(BuildContext context, TextTheme textTheme) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
            child: Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _handleExitTimetable,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_back_rounded,
                          size: 26,
                          color: _headerAzureColor,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Home',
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
          const Divider(
            height: 2.5,
            thickness: 5,
            color: _headerDividerBlue,
          ),
        ],
      ),
    );
  }

  Widget _buildLandscapeWeeklyTimetableView(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
    List<ClassSchedule> allClasses,
  ) {
    final visibleDays =
        _dayOrder.where((day) => _selectedFilterDays.contains(day)).toList();
    final activeDays = visibleDays.isNotEmpty ? visibleDays : _dayOrder;
    final visibleClasses =
        allClasses.where((c) => activeDays.contains(c.dayOfWeek)).toList();
    int minHour = 7;
    int maxHour = 19;
    final parsedRanges = <String, ({int startMin, int endMin})>{};
    for (final item in visibleClasses) {
      final start = _parseMinutesFromMidnight(item.startTime);
      var end = _parseMinutesFromMidnight(item.endTime);
      if (start == null || end == null) continue;
      if (end <= start) {
        end = start + 60;
      }
      parsedRanges[item.id] = (startMin: start, endMin: end);
      final startHour = start ~/ 60;
      final endHour = (end + 59) ~/ 60;
      if (startHour < minHour) minHour = startHour;
      if (endHour > maxHour) maxHour = endHour;
    }
    minHour = minHour.clamp(0, 22);
    maxHour = maxHour.clamp(minHour + 1, 24);
    final totalHours = maxHour - minHour;
    final startBoundaryMin = minHour * 60;
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final viewportHeight = constraints.maxHeight;
        const double leftMarginSpace = 12.0;
        const double rightMarginSpace = 76.0;
        const double topPadding = 10.0;
        const double bottomPadding = 10.0;
        const double borderThickness = 1.2;
        final canvasWidth =
            (viewportWidth - leftMarginSpace - rightMarginSpace)
                .clamp(220.0, double.infinity);
        final canvasHeight = (viewportHeight - topPadding - bottomPadding)
            .clamp(180.0, double.infinity);
        final innerWidth = canvasWidth - (borderThickness * 2);
        final innerHeight = canvasHeight - (borderThickness * 2);
        const double dayHeaderHeight = 32.0;
        const double timeAxisWidth = 54.0;
        final gridBodyHeight = innerHeight - dayHeaderHeight;
        final hourRowHeight = gridBodyHeight / totalHours;
        final dayColWidth = ((innerWidth - timeAxisWidth) / activeDays.length)
            .clamp(24.0, double.infinity);
        const Color gridLineColor = Color(0xFFE5EAEF);
        const Color activeDayOutlineColor = _headerAzureColor;
        const Color axisTextColor = Color(0xFF6B7280);
        final todayName = _getDefaultFilterDay();
        final activeDayIndex = activeDays.indexOf(todayName);
        return InteractiveViewer(
          transformationController: _timetableZoomController,
          minScale: 1.0,
          maxScale: 4.0,
          boundaryMargin: const EdgeInsets.all(80),
          child: SizedBox(
            width: viewportWidth,
            height: viewportHeight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                leftMarginSpace,
                topPadding,
                rightMarginSpace,
                bottomPadding,
              ),
              child: Container(
                width: canvasWidth,
                height: canvasHeight,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: gridLineColor,
                    width: borderThickness,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Column(
                    children: [
                      Container(
                        height: dayHeaderHeight,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF9FBFD),
                          border: Border(
                            bottom: BorderSide(
                              color: gridLineColor,
                              width: borderThickness,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: timeAxisWidth),
                            ...activeDays.map((day) {
                              final isToday = day == todayName;
                              return Container(
                                width: dayColWidth,
                                height: dayHeaderHeight,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isToday
                                      ? _headerAzureColor
                                      : Colors.transparent,
                                  border: const Border(
                                    left: BorderSide(
                                      color: gridLineColor,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  _formatShortDayHeader(day),
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.clip,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 11,
                                    fontWeight: isToday
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    letterSpacing: 0.4,
                                    color:
                                        isToday ? Colors.white : axisTextColor,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: innerWidth,
                        height: gridBodyHeight,
                        child: Stack(
                          children: [
                            ...List.generate(totalHours, (index) {
                              final hour = minHour + index;
                              final topOffset = index * hourRowHeight;
                              return Positioned(
                                left: 0,
                                right: 0,
                                top: topOffset,
                                height: hourRowHeight,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: timeAxisWidth,
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          right: 6,
                                          top: 2,
                                        ),
                                        child: Text(
                                          _formatHourAxisLabel(hour),
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w500,
                                            color: axisTextColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          border: Border(
                                            top: index == 0
                                                ? BorderSide.none
                                                : const BorderSide(
                                                    color: gridLineColor,
                                                    width: 1,
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            ...List.generate(activeDays.length, (dayIndex) {
                              final leftOffset =
                                  timeAxisWidth + (dayIndex * dayColWidth);
                              return Positioned(
                                left: leftOffset,
                                top: 0,
                                bottom: 0,
                                width: dayColWidth,
                                child: Container(
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      left: BorderSide(
                                        color: gridLineColor,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                            if (activeDayIndex >= 0)
                              Positioned(
                                left: timeAxisWidth +
                                    (activeDayIndex * dayColWidth),
                                top: 0,
                                bottom: 0,
                                width: dayColWidth,
                                child: IgnorePointer(
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      border: Border(
                                        left: BorderSide(
                                          color: activeDayOutlineColor,
                                          width: 1.5,
                                        ),
                                        right: BorderSide(
                                          color: activeDayOutlineColor,
                                          width: 1.5,
                                        ),
                                        bottom: BorderSide(
                                          color: activeDayOutlineColor,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ...visibleClasses.map((item) {
                              final range = parsedRanges[item.id];
                              final dayIndex =
                                  activeDays.indexOf(item.dayOfWeek);
                              if (range == null || dayIndex < 0) {
                                return const SizedBox.shrink();
                              }
                              final startOffsetHours =
                                  (range.startMin - startBoundaryMin) / 60.0;
                              final durationHours =
                                  (range.endMin - range.startMin) / 60.0;
                              final topPx =
                                  (startOffsetHours * hourRowHeight) + 1.5;
                              final heightPx =
                                  (durationHours * hourRowHeight - 3.0)
                                      .clamp(18.0, gridBodyHeight);
                              final leftPx = timeAxisWidth +
                                  (dayIndex * dayColWidth) +
                                  2.5;
                              final widthPx =
                                  (dayColWidth - 5.0).clamp(20.0, dayColWidth);
                              final palette = _getScheduleBlockPalette(item);
                              final showSeparateBanner = heightPx >= 32.0;
                              final timeRangeLabel =
                                  '${item.startTime} - ${item.endTime}';
                              final subjectCodeLabel = item.subjectCode.trim();
                              final innerTextWidth =
                                  (widthPx - 6.0).clamp(6.0, widthPx);
                              final bannerFontSize = _computeFittedFontSize(
                                text: timeRangeLabel,
                                maxWidth: innerTextWidth,
                                maxHeight: 14.0,
                                fontWeight: FontWeight.w500,
                                preferredSize: 7.5,
                              );
                              final codeFontSize = _computeFittedFontSize(
                                text: subjectCodeLabel,
                                maxWidth: innerTextWidth,
                                maxHeight: (heightPx - 20.0).clamp(6.0, 24.0),
                                fontWeight: FontWeight.w700,
                                preferredSize: 9.5,
                              );
                              final halfLineHeight =
                                  ((heightPx - 3.0) / 2.0).clamp(3.0, 20.0);
                              final fittedTimeSize = _computeFittedFontSize(
                                text: timeRangeLabel,
                                maxWidth: innerTextWidth,
                                maxHeight: halfLineHeight,
                                fontWeight: FontWeight.w500,
                                preferredSize: 8.0,
                              );
                              final fittedCodeSize = _computeFittedFontSize(
                                text: subjectCodeLabel,
                                maxWidth: innerTextWidth,
                                maxHeight: halfLineHeight,
                                fontWeight: FontWeight.w700,
                                preferredSize: 8.0,
                              );
                              final compactLabelFontSize = math.min(
                                fittedTimeSize,
                                fittedCodeSize,
                              );
                              return Positioned(
                                left: leftPx,
                                top: topPx,
                                width: widthPx,
                                height: heightPx,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: palette.cardFill,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: palette.borderColor,
                                      width: 0.9,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: showSeparateBanner
                                        ? Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 4,
                                                  vertical: 2,
                                                ),
                                                color: palette.headerFill,
                                                child: Text(
                                                  timeRangeLabel,
                                                  textAlign: TextAlign.center,
                                                  maxLines: 1,
                                                  softWrap: false,
                                                  overflow: TextOverflow.clip,
                                                  style: TextStyle(
                                                    fontFamily: 'Poppins',
                                                    fontSize: bannerFontSize,
                                                    fontWeight: FontWeight.w500,
                                                    color: palette.textColor,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.fromLTRB(
                                                    4,
                                                    2,
                                                    4,
                                                    2,
                                                  ),
                                                  child: Center(
                                                    child: Text(
                                                      subjectCodeLabel,
                                                      textAlign: TextAlign.center,
                                                      maxLines: 1,
                                                      softWrap: false,
                                                      overflow:
                                                          TextOverflow.clip,
                                                      style: TextStyle(
                                                        fontFamily: 'Poppins',
                                                        fontSize: codeFontSize,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color:
                                                            palette.textColor,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          )
                                        : Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Expanded(
                                                child: Container(
                                                  color: palette.headerFill,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 3,
                                                    vertical: 1.5,
                                                  ),
                                                  child: LayoutBuilder(
                                                    builder: (context, slot) {
                                                      final slotSize =
                                                          _computeFittedFontSize(
                                                        text: timeRangeLabel,
                                                        maxWidth: slot.maxWidth,
                                                        maxHeight:
                                                            slot.maxHeight,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        preferredSize:
                                                            compactLabelFontSize,
                                                      );
                                                      final sharedSize = math.min(
                                                        compactLabelFontSize,
                                                        slotSize,
                                                      );
                                                      return Center(
                                                        child: Text(
                                                          timeRangeLabel,
                                                          textAlign:
                                                              TextAlign.center,
                                                          maxLines: 1,
                                                          softWrap: false,
                                                          overflow:
                                                              TextOverflow.clip,
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            fontSize:
                                                                sharedSize,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: palette
                                                                .textColor,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 3,
                                                    vertical: 1.5,
                                                  ),
                                                  child: LayoutBuilder(
                                                    builder: (context, slot) {
                                                      final slotSize =
                                                          _computeFittedFontSize(
                                                        text: subjectCodeLabel,
                                                        maxWidth: slot.maxWidth,
                                                        maxHeight:
                                                            slot.maxHeight,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        preferredSize:
                                                            compactLabelFontSize,
                                                      );
                                                      final sharedSize = math.min(
                                                        compactLabelFontSize,
                                                        slotSize,
                                                      );
                                                      return Center(
                                                        child: Text(
                                                          subjectCodeLabel,
                                                          textAlign:
                                                              TextAlign.center,
                                                          maxLines: 1,
                                                          softWrap: false,
                                                          overflow:
                                                              TextOverflow.clip,
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            fontSize:
                                                                sharedSize,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color:
                                                                palette
                                                                    .textColor,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSelectionCheckbox(bool isSelected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: isSelected ? _darkGrayColor : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: _darkGrayColor,
          width: 2,
        ),
      ),
      child: isSelected
          ? const Icon(
              Icons.check,
              size: 18,
              color: Colors.white,
            )
          : null,
    );
  }

  Widget _buildEditIconWithShadow(Color primaryPencilColor) {
    const double editIconSize = 32;
    return SizedBox(
      width: editIconSize + 4,
      height: editIconSize + 4,
      child: Stack(
        alignment: Alignment.topLeft,
        children: [
          Transform.translate(
            offset: const Offset(3.5, 3.5),
            child: const Icon(
              Icons.edit,
              size: editIconSize,
              color: _editIconShadowColor,
            ),
          ),
          Icon(
            Icons.edit,
            size: editIconSize,
            color: primaryPencilColor,
          ),
        ],
      ),
    );
  }

  Widget _buildTimetableScheduleCard(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
    ClassSchedule item,
    bool isSelected,
  ) {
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
    final subjectHeaderText =
        '${item.subjectCode.trim()}: ${item.subjectName.trim()}';
    final formattedInstructor = _truncateWithEllipsis(
      item.instructor,
      _maxInstructorChars,
    );
    final formattedRoom = _truncateWithEllipsis(
      item.room,
      _maxRoomChars,
    );
    return Card(
      color: colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: _isSelectionMode && isSelected
              ? _darkGrayColor
              : colorScheme.outlineVariant,
          width: _isSelectionMode && isSelected ? 1.8 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _CardCornerCirclesPainter(
                  topRightColor:
                      colorScheme.primaryContainer.withValues(alpha: 0.35),
                  bottomLeftColor: _darkGrayColor.withValues(alpha: 0.12),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (_isSelectionMode) ...[
                    _buildSelectionCheckbox(isSelected),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(
                            right: !_isSelectionMode ? 36 : 0,
                          ),
                          child: Text(
                            subjectHeaderText,
                            textAlign: TextAlign.left,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(
                              color: _darkGrayColor,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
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
                                      text: 'Instructor: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(text: formattedInstructor),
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
                                    text: 'Day: ',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  TextSpan(text: item.dayOfWeek),
                                ],
                              ),
                            ),
                          ],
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
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(
                                      text:
                                          '${item.startTime} - ${item.endTime}',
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
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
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
            ),
            if (!_isSelectionMode)
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    _removeFilterDropdownOverlay();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ClassFormScreen(
                          existingClass: item,
                        ),
                      ),
                    );
                  },
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: _buildEditIconWithShadow(colorScheme.primary),
                    ),
                  ),
                ),
              ),
            if (_isSelectionMode)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _toggleSelection(item.id),
                  child: const SizedBox.expand(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionCountBadge(int count) {
    return Container(
      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _darkGrayColor,
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        maxLines: 1,
        softWrap: false,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: _darkGrayColor,
          height: 1.1,
        ),
      ),
    );
  }

  Widget _buildFloatingActionControls(List<ClassSchedule> filteredClasses) {
    final selectedCount = _selectedIds.length;
    final hasSelection = selectedCount > 0;
    const buttonGap = 14.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: _orientationTealShadowColor,
                offset: Offset(0, 5),
                blurRadius: 0,
              ),
            ],
          ),
          child: FloatingActionButton(
            heroTag: 'orientation_timetable_fab',
            onPressed: _toggleLandscapeOrientation,
            backgroundColor: _orientationTealMainColor,
            foregroundColor: _orientationTealLightIconColor,
            elevation: 0,
            focusElevation: 0,
            hoverElevation: 0,
            highlightElevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.screen_rotation,
              size: 32,
              color: _orientationTealLightIconColor,
            ),
          ),
        ),
        const SizedBox(height: buttonGap),
        CompositedTransformTarget(
          link: _filterDropdownLink,
          child: DecoratedBox(
            key: _filterButtonKey,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: _filterButtonShadowColor,
                  offset: Offset(0, 5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: FloatingActionButton(
              heroTag: 'filter_timetable_fab',
              onPressed: _toggleFilterDropdown,
              backgroundColor: _headerAzureColor,
              foregroundColor: Colors.white,
              elevation: 0,
              focusElevation: 0,
              hoverElevation: 0,
              highlightElevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.filter_alt,
                size: 34,
                color: Colors.white,
              ),
            ),
          ),
        ),
        if (!_isLandscapeMode) ...[
          const SizedBox(height: buttonGap),
          if (_isSelectionMode) ...[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: _darkGrayColor,
                        offset: Offset(0, 5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: _exitSelectionMode,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _darkGrayColor,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        side: const BorderSide(
                          color: _darkGrayColor,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: _darkGrayColor,
                            offset: Offset(0, 5),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: SizedBox(
                        height: 46,
                        child: FilledButton.icon(
                          onPressed: hasSelection
                              ? () => _confirmDeleteSelected(filteredClasses)
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: _lightGrayColor,
                            foregroundColor: _darkGrayColor,
                            disabledBackgroundColor:
                                _lightGrayColor.withValues(alpha: 0.65),
                            disabledForegroundColor:
                                _darkGrayColor.withValues(alpha: 0.55),
                            elevation: 0,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          icon: const Icon(Icons.delete, size: 22),
                          label: const Text('Delete'),
                        ),
                      ),
                    ),
                    if (hasSelection)
                      Positioned(
                        top: -9,
                        left: -9,
                        child: _buildSelectionCountBadge(selectedCount),
                      ),
                  ],
                ),
              ],
            ),
          ] else ...[
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: _darkGrayColor,
                    offset: Offset(0, 5),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: FloatingActionButton(
                heroTag: 'delete_timetable_fab',
                onPressed:
                    filteredClasses.isEmpty ? null : _enterSelectionMode,
                backgroundColor: _lightGrayColor,
                foregroundColor: _darkGrayColor,
                elevation: 0,
                focusElevation: 0,
                hoverElevation: 0,
                highlightElevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.delete,
                  size: 34,
                  color: _darkGrayColor,
                ),
              ),
            ),
          ],
          const SizedBox(height: buttonGap),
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
            child: FloatingActionButton(
              heroTag: 'add_timetable_fab',
              onPressed: () {
                _removeFilterDropdownOverlay();
                if (_isSelectionMode) {
                  _exitSelectionMode();
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ClassFormScreen(
                      returnLabel: 'Weekly View',
                    ),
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
              child: const Icon(
                Icons.add,
                size: 38,
                color: _oliveShadowColor,
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_isLandscapeMode,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && _isLandscapeMode) {
          await _handleExitTimetable();
        }
      },
      child: StreamBuilder<List<ClassSchedule>>(
        stream: _databaseService.getClassesStream(),
        builder: (context, snapshot) {
          final allClasses = List<ClassSchedule>.from(snapshot.data ?? []);
          final filteredClasses = allClasses
              .where((c) => _selectedFilterDays.contains(c.dayOfWeek))
              .toList()
            ..sort((a, b) => _dayOrder
                .indexOf(a.dayOfWeek)
                .compareTo(_dayOrder.indexOf(b.dayOfWeek)));
          return Scaffold(
            backgroundColor: Colors.white,
            floatingActionButton: _buildFloatingActionControls(filteredClasses),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.endFloat,
            body: _isLandscapeMode
                ? Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Color(0xFFC8DCE8),
                          Colors.white,
                        ],
                      ),
                    ),
                    child: SafeArea(
                      child: Builder(
                        builder: (context) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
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
                          return _buildLandscapeWeeklyTimetableView(
                            context,
                            colorScheme,
                            textTheme,
                            allClasses,
                          );
                        },
                      ),
                    ),
                  )
                : Column(
                    children: [
                      SafeArea(
                        bottom: false,
                        child: _buildHeaderBar(context, textTheme),
                      ),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Color(0xFFC8DCE8),
                                Colors.white,
                              ],
                            ),
                          ),
                          child: Builder(
                            builder: (context) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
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
                              if (allClasses.isEmpty) {
                                return Center(
                                  child: Container(
                                    margin: const EdgeInsets.all(16),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: colorScheme.outlineVariant,
                                      ),
                                    ),
                                    child: Text(
                                      'No classes found in Realtime Database.',
                                      style: textTheme.bodyMedium,
                                    ),
                                  ),
                                );
                              }
                              if (filteredClasses.isEmpty) {
                                return Center(
                                  child: Container(
                                    margin: const EdgeInsets.all(16),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: colorScheme.outlineVariant,
                                      ),
                                    ),
                                    child: Text(
                                      'No classes scheduled for the selected day filter.',
                                      textAlign: TextAlign.center,
                                      style: textTheme.bodyMedium,
                                    ),
                                  ),
                                );
                              }
                              return ListView.builder(
                                key: const PageStorageKey<String>(
                                  'timetable_portrait_list',
                                ),
                                controller: _portraitScrollController,
                                padding:
                                    const EdgeInsets.fromLTRB(12, 12, 12, 290),
                                itemCount: filteredClasses.length,
                                itemBuilder: (context, index) {
                                  final item = filteredClasses[index];
                                  final isSelected =
                                      _selectedIds.contains(item.id);
                                  return _buildTimetableScheduleCard(
                                    context,
                                    colorScheme,
                                    textTheme,
                                    item,
                                    isSelected,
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
        },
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