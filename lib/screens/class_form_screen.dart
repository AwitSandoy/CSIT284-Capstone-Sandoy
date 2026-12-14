import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/class_schedule.dart';
import '../models/realtime_database_service.dart';

class ClassFormScreen extends StatefulWidget {
  final ClassSchedule? existingClass;
  final String? returnLabel;

  const ClassFormScreen({
    super.key,
    this.existingClass,
    this.returnLabel,
  });

  @override
  State<ClassFormScreen> createState() => _ClassFormScreenState();
}

class _ClassFormScreenState extends State<ClassFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _databaseService = RealtimeDatabaseService();
  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _startController;
  late final TextEditingController _endController;
  late final TextEditingController _roomController;
  late final TextEditingController _instructorController;

  final LayerLink _dayDropdownLink = LayerLink();
  final GlobalKey _dayFieldKey = GlobalKey();
  OverlayEntry? _dayDropdownEntry;
  bool _isDayDropdownOpen = false;

  String _selectedDay = 'Monday';
  bool _highlightDuplicateFields = false;
  bool _isSaving = false;

  // Olive green palette derived from #D2DCB6
  static const Color _addOutlineGreen = Color(0xFFD2DCB6);
  static const Color _addDarkGreen = Color(0xFF5C6B32);
  static const Color _addLighterShadowGreen = Color(0xFF8CA05A);

  // Azure blue palette for Edit mode
  static const Color _editBlue = Color(0xFF24526C);
  static const Color _editSoftGradientBlue = Color(0xFFC8DCE8);
  static const Color _editLighterShadowBlue = Color(0xFF5D92B0);

  // Readable muted grey derived from the #D9D9D9 palette color for white surfaces
  static const Color _sampleLabelGrey = Color(0xFF8C8C8C);

  final List<String> _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  bool get _isAddMode => widget.existingClass == null;

  Color _accentColor(ColorScheme colorScheme) =>
      _isAddMode ? _addDarkGreen : _editBlue;

  Color get _buttonShadowColor =>
      _isAddMode ? _addLighterShadowGreen : _editLighterShadowBlue;

  @override
  void initState() {
    super.initState();
    final item = widget.existingClass;
    _codeController = TextEditingController(text: item?.subjectCode ?? '');
    _nameController = TextEditingController(text: item?.subjectName ?? '');
    _startController = TextEditingController(text: item?.startTime ?? '08:00 AM');
    _endController = TextEditingController(text: item?.endTime ?? '10:00 AM');
    _roomController = TextEditingController(text: item?.room ?? '');
    _instructorController = TextEditingController(text: item?.instructor ?? '');
    if (item != null && _days.contains(item.dayOfWeek)) {
      _selectedDay = item.dayOfWeek;
    }
    for (final controller in [
      _codeController,
      _nameController,
      _startController,
      _endController,
      _roomController,
      _instructorController,
    ]) {
      controller.addListener(_clearDuplicateHighlight);
    }
  }

  void _clearDuplicateHighlight() {
    if (_highlightDuplicateFields && mounted) {
      setState(() {
        _highlightDuplicateFields = false;
      });
    }
  }

  void _removeDayDropdownOverlay({bool notifyState = true}) {
    _dayDropdownEntry?.remove();
    _dayDropdownEntry = null;
    if (notifyState && mounted) {
      setState(() {
        _isDayDropdownOpen = false;
      });
    } else {
      _isDayDropdownOpen = false;
    }
  }

  void _toggleDayDropdown(Color accent) {
    if (_isDayDropdownOpen) {
      _removeDayDropdownOverlay();
    } else {
      _openDayDropdownOverlay(accent);
    }
  }

  void _openDayDropdownOverlay(Color accent) {
    final renderBox =
        _dayFieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final fieldSize = renderBox.size;
    final optionHighlightColor = _isAddMode
        ? const Color(0xFFEAEED8)
        : const Color(0xFFDCE9F1);

    _dayDropdownEntry = OverlayEntry(
      builder: (overlayContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _removeDayDropdownOverlay,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _dayDropdownLink,
              showWhenUnlinked: false,
              offset: Offset(0, fieldSize.height + 6),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: fieldSize.width,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: accent,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _buttonShadowColor,
                        offset: const Offset(0, 4),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10.5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: _days.map((day) {
                        final isSelected = day == _selectedDay;
                        return InkWell(
                          onTap: () {
                            setState(() {
                              _selectedDay = day;
                              _highlightDuplicateFields = false;
                            });
                            _removeDayDropdownOverlay();
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            color: isSelected
                                ? optionHighlightColor
                                : Colors.white,
                            child: Text(
                              day,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: accent,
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

    Overlay.of(context).insert(_dayDropdownEntry!);
    setState(() {
      _isDayDropdownOpen = true;
    });
  }

  @override
  void dispose() {
    _removeDayDropdownOverlay(notifyState: false);
    for (final controller in [
      _codeController,
      _nameController,
      _startController,
      _endController,
      _roomController,
      _instructorController,
    ]) {
      controller.removeListener(_clearDuplicateHighlight);
    }
    _codeController.dispose();
    _nameController.dispose();
    _startController.dispose();
    _endController.dispose();
    _roomController.dispose();
    _instructorController.dispose();
    super.dispose();
  }

  bool _isExactDuplicate(ClassSchedule candidate, List<ClassSchedule> existing) {
    String norm(String s) => s.trim().toLowerCase();
    for (final item in existing) {
      if (widget.existingClass != null && item.id == widget.existingClass!.id) {
        continue;
      }
      final sameSchedule = norm(item.subjectCode) == norm(candidate.subjectCode) &&
          norm(item.subjectName) == norm(candidate.subjectName) &&
          norm(item.dayOfWeek) == norm(candidate.dayOfWeek) &&
          norm(item.startTime) == norm(candidate.startTime) &&
          norm(item.endTime) == norm(candidate.endTime) &&
          norm(item.room) == norm(candidate.room) &&
          norm(item.instructor) == norm(candidate.instructor);
      if (sameSchedule) return true;
    }
    return false;
  }

  Future<void> _showDuplicateDialog() async {
    _removeDayDropdownOverlay();
    final colorScheme = Theme.of(context).colorScheme;
    final accent = _accentColor(colorScheme);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          icon: Icon(Icons.warning_amber_rounded, color: accent),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  'Duplicate Class Schedule',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Close',
                icon: Icon(Icons.close, color: colorScheme.onSurface),
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
          content: Text(
            'This class schedule already exists. Please enter a different one.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _highlightDuplicateFields = true;
    });
  }

  Future<void> _saveClass() async {
    _removeDayDropdownOverlay();
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() {
      _highlightDuplicateFields = false;
      _isSaving = true;
    });
    final schedule = ClassSchedule(
      id: widget.existingClass?.id ?? '',
      subjectCode: _codeController.text.trim(),
      subjectName: _nameController.text.trim(),
      dayOfWeek: _selectedDay,
      startTime: _startController.text.trim(),
      endTime: _endController.text.trim(),
      room: _roomController.text.trim(),
      instructor: _instructorController.text.trim(),
    );
    try {
      if (widget.existingClass == null) {
        final currentClasses = await _databaseService.getClassesStream().first;
        if (_isExactDuplicate(schedule, currentClasses)) {
          if (mounted) {
            await _showDuplicateDialog();
          }
          return;
        }
        await _databaseService.addClass(schedule);
      } else {
        await _databaseService.updateClass(schedule);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    bool isSampleField = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = _accentColor(colorScheme);
    final defaultBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(
        color: _isAddMode ? _addOutlineGreen : _editSoftGradientBlue,
        width: 1.5,
      ),
    );
    final redBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.red, width: 2),
    );
    return InputDecoration(
      labelText: labelText,
      labelStyle: TextStyle(
        fontFamily: 'Calibri',
        fontSize: 15,
        color: isSampleField ? _sampleLabelGrey : null,
        fontStyle: isSampleField ? FontStyle.italic : FontStyle.normal,
      ),
      floatingLabelStyle: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        fontStyle: FontStyle.normal,
        color: _highlightDuplicateFields ? Colors.red : accent,
      ),
      helperStyle: const TextStyle(fontFamily: 'Calibri'),
      errorStyle: const TextStyle(fontFamily: 'Calibri'),
      filled: true,
      fillColor: Colors.white,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      border: defaultBorder,
      enabledBorder: _highlightDuplicateFields ? redBorder : defaultBorder,
      focusedBorder: _highlightDuplicateFields
          ? redBorder
          : OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: accent, width: 2),
            ),
    );
  }

  Widget _buildSectionGap({
    required double fieldWidth,
    required Color dashColor,
  }) {
    final double gapHeight = (fieldWidth * 0.11).clamp(32.0, 56.0);
    return SizedBox(
      height: gapHeight,
      width: fieldWidth,
      child: Center(
        child: CustomPaint(
          size: Size(fieldWidth, 1.5),
          painter: _DashedLinePainter(color: dashColor),
        ),
      ),
    );
  }

  TimeOfDay _parseTime(String formatted) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(formatted.trim());
    if (match == null) return const TimeOfDay(hour: 8, minute: 0);
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final hourStr = hour.toString().padLeft(2, '0');
    final minuteStr = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hourStr:$minuteStr $period';
  }

  Future<void> _pickTime(TextEditingController controller) async {
    _removeDayDropdownOverlay();
    final picked = await showTimePicker(
      context: context,
      initialTime: _parseTime(controller.text),
    );
    if (picked != null) {
      setState(() {
        controller.text = _formatTime(picked);
        _highlightDuplicateFields = false;
      });
    }
  }

  Widget _buildHeaderBar(TextTheme textTheme, bool isEditing) {
    final headerAccent = _isAddMode ? _addDarkGreen : _editBlue;
    final dividerColor = _isAddMode ? _addOutlineGreen : _editSoftGradientBlue;
    final titleText = isEditing ? 'Edit Class Schedule' : 'Add Class Schedule';
    final returnLabel = isEditing
        ? 'Return to Weekly View'
        : (widget.returnLabel ?? 'Return to Home');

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
                    _removeDayDropdownOverlay(notifyState: false);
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
                            strokeColor: headerAccent,
                            gloveColor: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          returnLabel,
                          style: TextStyle(
                            fontFamily: 'Calibri',
                            fontSize: 15,
                            color: headerAccent,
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
                      titleText,
                      textAlign: TextAlign.right,
                      style: textTheme.titleLarge?.copyWith(
                        color: headerAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: 2.5,
            thickness: 5,
            color: dividerColor,
          ),
        ],
      ),
    );
  }

  Widget _buildDayField(Color accent, TextStyle? scheduleValueStyle) {
    return CompositedTransformTarget(
      link: _dayDropdownLink,
      child: GestureDetector(
        onTap: () => _toggleDayDropdown(accent),
        child: InputDecorator(
          key: _dayFieldKey,
          isFocused: _isDayDropdownOpen,
          decoration: _fieldDecoration(
            labelText: 'Day of Week',
            suffixIcon: Icon(
              _isDayDropdownOpen ? Icons.arrow_drop_up : Icons.arrow_drop_down,
              color: accent,
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 48),
              Expanded(
                child: Text(
                  _selectedDay,
                  textAlign: TextAlign.center,
                  style: scheduleValueStyle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingClass != null;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = _accentColor(colorScheme);
    final dashColor = _isAddMode
        ? _addDarkGreen.withValues(alpha: 0.45)
        : _editBlue.withValues(alpha: 0.45);
    final scheduleValueStyle = textTheme.bodyLarge?.copyWith(
      fontFamily: 'Poppins',
      fontWeight: FontWeight.w700,
      color: accent,
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: _isAddMode
                ? const [
                    _addOutlineGreen,
                    Colors.white,
                  ]
                : const [
                    _editSoftGradientBlue,
                    Colors.white,
                  ],
          ),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: _buildHeaderBar(textTheme, isEditing),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final fieldWidth = constraints.maxWidth - 32.0;
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      children: [
                        TextFormField(
                          controller: _codeController,
                          style: textTheme.bodyLarge,
                          onTap: _removeDayDropdownOverlay,
                          decoration: _fieldDecoration(
                            labelText: 'Subject Code (e.g., CSIT-284)',
                            isSampleField: true,
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameController,
                          style: textTheme.bodyLarge,
                          onTap: _removeDayDropdownOverlay,
                          decoration: _fieldDecoration(
                            labelText:
                                'Subject Name (e.g., Platform-based Development 3 (Mobile))',
                            isSampleField: true,
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Required' : null,
                        ),
                        _buildSectionGap(
                          fieldWidth: fieldWidth,
                          dashColor: dashColor,
                        ),
                        _buildDayField(accent, scheduleValueStyle),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _startController,
                                style: scheduleValueStyle,
                                textAlign: TextAlign.center,
                                readOnly: true,
                                onTap: () => _pickTime(_startController),
                                decoration: _fieldDecoration(
                                  labelText: 'Start Time',
                                  prefixIcon: const SizedBox(width: 48),
                                  suffixIcon: Icon(
                                    Icons.access_time,
                                    color: accent,
                                  ),
                                ),
                                validator: (v) =>
                                    v == null || v.isEmpty ? 'Required' : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _endController,
                                style: scheduleValueStyle,
                                textAlign: TextAlign.center,
                                readOnly: true,
                                onTap: () => _pickTime(_endController),
                                decoration: _fieldDecoration(
                                  labelText: 'End Time',
                                  prefixIcon: const SizedBox(width: 48),
                                  suffixIcon: Icon(
                                    Icons.access_time,
                                    color: accent,
                                  ),
                                ),
                                validator: (v) =>
                                    v == null || v.isEmpty ? 'Required' : null,
                              ),
                            ),
                          ],
                        ),
                        _buildSectionGap(
                          fieldWidth: fieldWidth,
                          dashColor: dashColor,
                        ),
                        TextFormField(
                          controller: _roomController,
                          style: textTheme.bodyLarge,
                          onTap: _removeDayDropdownOverlay,
                          decoration: _fieldDecoration(
                            labelText: 'Room Code (e.g., NGE 102)',
                            isSampleField: true,
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _instructorController,
                          style: textTheme.bodyLarge,
                          onTap: _removeDayDropdownOverlay,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z. ]'),
                            ),
                          ],
                          decoration: _fieldDecoration(
                            labelText:
                                'Instructor\'s Name (e.g., Albert Z. Espinoza Jr.)',
                            isSampleField: true,
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Required';
                            }
                            final trimmed = v.trim();
                            if (trimmed.isEmpty) {
                              return 'Instructor\'s name cannot consist of spaces only';
                            }
                            if (!RegExp(r'^[a-zA-Z. ]+$').hasMatch(trimmed)) {
                              return 'Only letters, spaces, and dots (.) are allowed';
                            }
                            return null;
                          },
                        ),
                      ],
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: _buttonShadowColor,
                          offset: const Offset(0, 5),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _isSaving ? null : _saveClass,
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        icon: const Icon(Icons.save),
                        label: Text(
                          isEditing
                              ? 'Update Class Schedule Info'
                              : 'Save Class Schedule Info',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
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

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double dashWidth;
  final double dashSpace;

  const _DashedLinePainter({
    required this.color,
    this.dashWidth = 6.0,
    this.dashSpace = 4.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;

    double startX = 0;
    final y = size.height / 2;
    while (startX < size.width) {
      final endX = (startX + dashWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(startX, y), Offset(endX, y), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.dashWidth != dashWidth ||
      oldDelegate.dashSpace != dashSpace;
}