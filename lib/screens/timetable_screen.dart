import 'package:flutter/material.dart';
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
  static const Color _headerDividerBlue = Color(0xFFC8DCE8);

  // Matches the Home screen Reminder card darkish-gray & Schedule card cut-off circle light-gray
  static const Color _darkGrayColor = Color.fromARGB(255, 143, 143, 143);
  static const Color _lightGrayColor = Color(0xFFCACCC7);

  // Display character limits so schedule card height remains completely uniform
  static const int _maxSubjectHeaderChars = 50;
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

  final RealtimeDatabaseService _databaseService = RealtimeDatabaseService();
  final LayerLink _filterDropdownLink = LayerLink();
  final GlobalKey _filterButtonKey = GlobalKey();
  OverlayEntry? _filterDropdownEntry;
  bool _isFilterDropdownOpen = false;
  late final Set<String> _selectedFilterDays;

  bool _isSelectionMode = false;
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _selectedFilterDays = {_getDefaultFilterDay()};
  }

  @override
  void dispose() {
    _removeFilterDropdownOverlay(notifyState: false);
    super.dispose();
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
              offset: const Offset(-horizontalGap, 130),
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
                            final defaultDay = _getDefaultFilterDay();
                            final isAlreadyDefault =
                                _selectedFilterDays.length == 1 &&
                                    _selectedFilterDays.contains(defaultDay);

                            return InkWell(
                              onTap:
                                  isAlreadyDefault ? null : _resetFilterToToday,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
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
                                vertical: 11,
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
                  onTap: () {
                    _removeFilterDropdownOverlay(notifyState: false);
                    Navigator.pop(context);
                  },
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
          const Divider(
            height: 2.5,
            thickness: 5,
            color: _headerDividerBlue,
          ),
        ],
      ),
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

    final formattedSubjectHeader = _truncateWithEllipsis(
      '${item.subjectCode}: ${item.subjectName}',
      _maxSubjectHeaderChars,
    );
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
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _isSelectionMode ? () => _toggleSelection(item.id) : null,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _CardCornerCirclesPainter(
                      topRightColor:
                          colorScheme.primaryContainer.withValues(alpha: 0.35),
                      bottomLeftColor:
                          _darkGrayColor.withValues(alpha: 0.12),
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
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Text(
                                    formattedSubjectHeader,
                                    textAlign: TextAlign.left,
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.clip,
                                    style: textTheme.titleMedium?.copyWith(
                                      color: _darkGrayColor,
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (!_isSelectionMode)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(8),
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
                                    child: Padding(
                                      padding: const EdgeInsets.all(2),
                                      child: Icon(
                                        Icons.edit,
                                        size: 24,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  )
                                else
                                  const SizedBox(height: 28),
                              ],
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingActionControls(List<ClassSchedule> filteredClasses) {
    final hasSelection = _selectedIds.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        CompositedTransformTarget(
          link: _filterDropdownLink,
          child: DecoratedBox(
            key: _filterButtonKey,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: _headerAzureColor,
                  offset: Offset(0, 5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: FloatingActionButton(
              heroTag: 'filter_timetable_fab',
              onPressed: _toggleFilterDropdown,
              backgroundColor: _headerDividerBlue,
              foregroundColor: _headerAzureColor,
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
                color: _headerAzureColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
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
              onPressed: filteredClasses.isEmpty ? null : _enterSelectionMode,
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
        const SizedBox(height: 14),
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
                    returnLabel: 'Return to Timetable',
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return StreamBuilder<List<ClassSchedule>>(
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
          body: Column(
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
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 230),
                        itemCount: filteredClasses.length,
                        itemBuilder: (context, index) {
                          final item = filteredClasses[index];
                          final isSelected = _selectedIds.contains(item.id);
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

    // Moved inward toward the middle from the right side
    canvas.drawCircle(
      Offset(size.width * 0.78, -12),
      size.height * 1.15,
      topRightPaint,
    );

    // Lower-left large sweeping circle rising from the bottom-left corner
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