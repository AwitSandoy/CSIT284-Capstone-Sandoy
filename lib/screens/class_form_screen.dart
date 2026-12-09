import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/class_schedule.dart';
import '../models/realtime_database_service.dart';

class ClassFormScreen extends StatefulWidget {
  final ClassSchedule? existingClass;

  const ClassFormScreen({super.key, this.existingClass});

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
  String _selectedDay = 'Monday';
  bool _highlightDuplicateFields = false;
  bool _isSaving = false;

  final List<String> _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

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

  @override
  void dispose() {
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
    final colorScheme = Theme.of(context).colorScheme;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          icon: Icon(Icons.warning_amber_rounded, color: colorScheme.primary),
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
    Widget? suffixIcon,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final defaultBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: colorScheme.outlineVariant, width: 1.5),
    );
    final redBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.red, width: 2),
    );
    return InputDecoration(
      labelText: labelText,
      labelStyle: const TextStyle(
        fontFamily: 'Calibri',
        fontSize: 15,
      ),
      floatingLabelStyle: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w500,
        color: _highlightDuplicateFields ? Colors.red : colorScheme.primary,
      ),
      helperStyle: const TextStyle(fontFamily: 'Calibri'),
      errorStyle: const TextStyle(fontFamily: 'Calibri'),
      filled: true,
      fillColor: colorScheme.surface,
      suffixIcon: suffixIcon,
      border: defaultBorder,
      enabledBorder: _highlightDuplicateFields ? redBorder : defaultBorder,
      focusedBorder: _highlightDuplicateFields
          ? redBorder
          : OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colorScheme.primary, width: 2),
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

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingClass != null;
    final isAddMode = !isEditing;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: isAddMode ? const Color(0xFFD2DCB6) : colorScheme.surface,
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Class Schedule' : 'Add Class Schedule'),
        backgroundColor: isAddMode ? const Color(0xFFD2DCB6) : colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: colorScheme.outlineVariant,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _codeController,
                style: textTheme.bodyLarge,
                decoration: _fieldDecoration(
                  labelText: 'Subject Code (e.g., CSIT-284)',
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                style: textTheme.bodyLarge,
                decoration: _fieldDecoration(
                  labelText:
                      'Subject Name (e.g., Platform-based Development 3 (Mobile))',
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedDay,
                style: textTheme.bodyLarge,
                dropdownColor: colorScheme.surface,
                decoration: _fieldDecoration(labelText: 'Day of Week'),
                items: _days
                    .map(
                      (d) => DropdownMenuItem(
                        value: d,
                        child: Text(d, style: textTheme.bodyLarge),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedDay = val;
                      _highlightDuplicateFields = false;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _startController,
                      style: textTheme.bodyLarge,
                      readOnly: true,
                      onTap: () => _pickTime(_startController),
                      decoration: _fieldDecoration(
                        labelText: 'Start Time',
                        suffixIcon: Icon(
                          Icons.access_time,
                          color: colorScheme.primary,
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
                      style: textTheme.bodyLarge,
                      readOnly: true,
                      onTap: () => _pickTime(_endController),
                      decoration: _fieldDecoration(
                        labelText: 'End Time',
                        suffixIcon: Icon(
                          Icons.access_time,
                          color: colorScheme.primary,
                        ),
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _roomController,
                style: textTheme.bodyLarge,
                decoration: _fieldDecoration(
                  labelText: 'Room Code (e.g., NGE 102)',
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _instructorController,
                style: textTheme.bodyLarge,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z.]')),
                ],
                decoration: _fieldDecoration(
                  labelText: 'Instructor\'s Name (e.g., Albert Z. Espinoza Jr.)',
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Required';
                  if (!RegExp(r'^[a-zA-Z.]+$').hasMatch(value)) {
                    return 'Only letters and dots (.) are allowed';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _isSaving ? null : _saveClass,
                style: FilledButton.styleFrom(
                  backgroundColor:
                      isAddMode ? const Color(0xFF24526C) : colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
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
            ],
          ),
        ),
      ),
    );
  }
}