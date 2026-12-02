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
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded),
          title: Row(
            children: [
              const Expanded(child: Text('Duplicate Class Schedule')),
              IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
          content: const Text(
            'This class schedule already exists. Please enter a different one.',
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
    final redBorder = OutlineInputBorder(
      borderSide: const BorderSide(color: Colors.red, width: 2),
      borderRadius: BorderRadius.circular(4),
    );
    return InputDecoration(
      labelText: labelText,
      suffixIcon: suffixIcon,
      border: const OutlineInputBorder(),
      enabledBorder: _highlightDuplicateFields ? redBorder : const OutlineInputBorder(),
      focusedBorder: _highlightDuplicateFields
          ? redBorder
          : OutlineInputBorder(
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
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

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Class Schedule' : 'Add Class Schedule'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _codeController,
                decoration: _fieldDecoration(
                  labelText: 'Subject Code (e.g., CSIT-284)',
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: _fieldDecoration(
                  labelText:
                      'Subject Name (e.g., Platform-based Development 3 (Mobile))',
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedDay,
                decoration: _fieldDecoration(labelText: 'Day of Week'),
                items: _days
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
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
                      readOnly: true,
                      onTap: () => _pickTime(_startController),
                      decoration: _fieldDecoration(
                        labelText: 'Start Time',
                        suffixIcon: const Icon(Icons.access_time),
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _endController,
                      readOnly: true,
                      onTap: () => _pickTime(_endController),
                      decoration: _fieldDecoration(
                        labelText: 'End Time',
                        suffixIcon: const Icon(Icons.access_time),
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
                decoration: _fieldDecoration(
                  labelText: 'Room Code (e.g., NGE 102)',
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _instructorController,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z.]')),
                ],
                decoration: _fieldDecoration(
                  labelText: 'Instructor\'s Name (e.g., Albert Espinoza Jr.)',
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