import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../../providers/providers.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../models/track.dart';
import '../../widgets/buttons.dart';
import '../../services/notification_service.dart';

class TrackFormScreen extends ConsumerStatefulWidget {
  final String? trackId;
  const TrackFormScreen({super.key, this.trackId});

  @override
  ConsumerState<TrackFormScreen> createState() => _TrackFormScreenState();
}

class _TrackFormScreenState extends ConsumerState<TrackFormScreen> {
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  Color _pickedColor = RunwayColors.brand;
  bool _colorSet = false;
  String _startDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
  String _endDate = DateFormat('yyyy-MM-dd').format(DateTime.now().add(const Duration(days: 365)));
  List<Map<String, dynamic>> _rateSchedule = [
    {'effectiveFrom': DateFormat('yyyy-MM-dd').format(DateTime.now()), 'hoursPerWeekday': 1.0}
  ];
  TimeOfDay? _slotStart;
  TimeOfDay? _slotEnd;
  bool _loading = false;
  String? _error;
  Track? _existing;

  @override
  void initState() {
    super.initState();
    if (widget.trackId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadExisting());
    }
  }

  void _loadExisting() {
    final tracks = ref.read(tracksProvider).valueOrNull ?? [];
    final track = tracks.firstWhere((t) => t.id == widget.trackId, orElse: () => tracks.first);
    setState(() {
      _existing = track;
      _titleController.text = track.title;
      _targetController.text = track.targetHours.toStringAsFixed(0);
      if (track.color != null) {
        try {
          _pickedColor = Color(int.parse(track.color!.replaceFirst('#', '0xFF')));
          _colorSet = true;
        } catch (_) {}
      }
      _startDate = track.startDate;
      _endDate = track.endDate;
      _rateSchedule = track.rateSchedule.map((r) => {
        'effectiveFrom': r.effectiveFrom,
        'hoursPerWeekday': r.hoursPerWeekday,
      }).toList();
      _slotStart = _parseTime(track.slotStart);
      _slotEnd = _parseTime(track.slotEnd);
    });
  }

  TimeOfDay? _parseTime(String? hhmm) {
    if (hhmm == null) return null;
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _toHhmm(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _colorHex(Color c) =>
      '#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final target = double.tryParse(_targetController.text);
    if (title.isEmpty || target == null) {
      setState(() => _error = 'Title and target hours are required.');
      return;
    }
    setState(() { _loading = true; _error = null; });

    final body = {
      'title': title,
      'targetHours': target,
      if (_colorSet) 'color': _colorHex(_pickedColor),
      'startDate': _startDate,
      'endDate': _endDate,
      'rateSchedule': _rateSchedule,
      'slotStart': _slotStart != null ? _toHhmm(_slotStart!) : null,
      'slotEnd': _slotEnd != null ? _toHhmm(_slotEnd!) : null,
    };

    try {
      String trackId;
      if (_existing != null) {
        await ref.read(trackServiceProvider).updateTrack(_existing!.id, body);
        trackId = _existing!.id;
      } else {
        final created = await ref.read(trackServiceProvider).createTrack(body);
        trackId = created.id;
      }

      // Schedule notification at slot start time
      if (_slotStart != null) {
        await NotificationService.scheduleDaily(
          trackId: trackId,
          trackTitle: title,
          hour: _slotStart!.hour,
          minute: _slotStart!.minute,
        );
      } else {
        await NotificationService.cancel(trackId);
      }

      ref.read(tracksProvider.notifier).load(includeArchived: true);
      ref.read(summaryProvider.notifier).load();
      if (mounted) context.pop();
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<String?> _pickDate(String initial) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(initial),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    return picked != null ? DateFormat('yyyy-MM-dd').format(picked) : null;
  }

  Future<TimeOfDay?> _pickTime(TimeOfDay initial) => showTimePicker(
    context: context,
    initialTime: initial,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
      child: child!,
    ),
  );

  void _openColorPicker() {
    Color temp = _pickedColor;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.rwSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Pick a color',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, color: context.rwTextPrimary)),
        content: SingleChildScrollView(
          child: HueRingPicker(
            pickerColor: temp,
            onColorChanged: (c) => temp = c,
            enableAlpha: false,
            displayThumbColor: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: context.rwTextSecondary)),
          ),
          TextButton(
            onPressed: () {
              setState(() { _pickedColor = temp; _colorSet = true; });
              Navigator.pop(ctx);
            },
            child: const Text('Select',
                style: TextStyle(color: RunwayColors.brand, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = _existing != null || widget.trackId != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Track' : 'New Track')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: Spacing.md),
            TextFormField(
              controller: _targetController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Target hours'),
            ),
            const SizedBox(height: Spacing.md),

            // ── Color ──────────────────────────────────────────────────────
            _SectionLabel('Color'),
            const SizedBox(height: Spacing.sm),
            GestureDetector(
              onTap: _openColorPicker,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  border: Border.all(color: context.rwBorder),
                  borderRadius: BorderRadius.circular(Spacing.radiusSm),
                  color: context.rwSurfaceElevated,
                ),
                child: Row(children: [
                  const SizedBox(width: Spacing.md),
                  Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _colorSet ? _pickedColor : Colors.transparent,
                      border: Border.all(
                        color: _colorSet ? _pickedColor.withValues(alpha: 0.6) : context.rwBorder,
                        width: 2,
                      ),
                      boxShadow: _colorSet
                          ? [BoxShadow(color: _pickedColor.withValues(alpha: 0.4), blurRadius: 8)]
                          : null,
                    ),
                    child: _colorSet ? null : Icon(Icons.colorize_rounded, size: 14, color: context.rwTextSecondary),
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(child: Text(
                    _colorSet ? _colorHex(_pickedColor) : 'Tap to choose a color',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                        color: _colorSet ? context.rwTextPrimary : context.rwTextSecondary),
                  )),
                  Icon(Icons.chevron_right_rounded, color: context.rwTextSecondary, size: 20),
                  const SizedBox(width: Spacing.sm),
                ]),
              ),
            ),
            const SizedBox(height: Spacing.md),

            // ── Dates ──────────────────────────────────────────────────────
            Row(children: [
              Expanded(child: _DateField(label: 'Start date', value: _startDate, onTap: () async {
                final d = await _pickDate(_startDate);
                if (d != null) setState(() => _startDate = d);
              })),
              const SizedBox(width: Spacing.md),
              Expanded(child: _DateField(label: 'End date', value: _endDate, onTap: () async {
                final d = await _pickDate(_endDate);
                if (d != null) setState(() => _endDate = d);
              })),
            ]),
            const SizedBox(height: Spacing.base),

            // ── Daily time slot ────────────────────────────────────────────
            _SectionLabel('Daily time slot'),
            const SizedBox(height: Spacing.sm),
            Row(children: [
              Expanded(child: _TimeField(
                label: 'Start',
                time: _slotStart,
                color: RunwayColors.brand,
                onTap: () async {
                  final t = await _pickTime(_slotStart ?? const TimeOfDay(hour: 9, minute: 0));
                  if (t != null) setState(() => _slotStart = t);
                },
                onClear: _slotStart != null ? () => setState(() => _slotStart = null) : null,
              )),
              const SizedBox(width: Spacing.md),
              Expanded(child: _TimeField(
                label: 'End',
                time: _slotEnd,
                color: RunwayColors.accentBlue,
                onTap: () async {
                  final t = await _pickTime(_slotEnd ?? _slotStart ?? const TimeOfDay(hour: 9, minute: 30));
                  if (t != null) setState(() => _slotEnd = t);
                },
                onClear: _slotEnd != null ? () => setState(() => _slotEnd = null) : null,
              )),
            ]),
            const SizedBox(height: 6),
            Text(
              'Notification fires at start time. Shows on dashboard as your timetable slot.',
              style: TextStyle(fontFamily: 'Poppins', fontSize: 11, color: context.rwTextSecondary),
            ),
            const SizedBox(height: Spacing.base),

            // ── Rate schedule ──────────────────────────────────────────────
            _SectionLabel('Rate schedule'),
            const SizedBox(height: Spacing.sm),
            ..._rateSchedule.asMap().entries.map((entry) {
              final i = entry.key;
              final row = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: Spacing.sm),
                child: Row(children: [
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: () async {
                        final d = await _pickDate(row['effectiveFrom'] as String);
                        if (d != null) setState(() => _rateSchedule[i]['effectiveFrom'] = d);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.md),
                        decoration: BoxDecoration(
                          border: Border.all(color: context.rwBorder),
                          borderRadius: BorderRadius.circular(Spacing.radiusSm),
                          color: context.rwSurfaceElevated,
                        ),
                        child: Text(row['effectiveFrom'] as String, style: Theme.of(context).textTheme.bodyMedium),
                      ),
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  Expanded(child: TextFormField(
                    initialValue: (row['hoursPerWeekday'] as double).toString(),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'h/day'),
                    onChanged: (v) => _rateSchedule[i]['hoursPerWeekday'] = double.tryParse(v) ?? 1.0,
                  )),
                  if (_rateSchedule.length > 1)
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, color: RunwayColors.accentPink, size: 20),
                      onPressed: () => setState(() => _rateSchedule.removeAt(i)),
                    ),
                ]),
              );
            }),
            TextButton.icon(
              onPressed: () => setState(() => _rateSchedule.add({'effectiveFrom': _endDate, 'hoursPerWeekday': 1.0})),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add rate entry'),
            ),
            if (_error != null) ...[
              const SizedBox(height: Spacing.md),
              Text(_error!, style: const TextStyle(color: RunwayColors.accentPink, fontSize: 13)),
            ],
            const SizedBox(height: Spacing.lg),
            PrimaryButton(label: isEdit ? 'Save changes' : 'Create track', loading: _loading, onPressed: _submit),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
    style: TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w600,
        letterSpacing: 0.8, color: context.rwTextSecondary));
}

class _TimeField extends StatelessWidget {
  final String label;
  final TimeOfDay? time;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  const _TimeField({required this.label, required this.time, required this.color, required this.onTap, this.onClear});

  String _fmt(TimeOfDay t) {
    final suffix = t.hour < 12 ? 'AM' : 'PM';
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final active = time != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          border: Border.all(color: active ? color.withValues(alpha: 0.5) : context.rwBorder),
          borderRadius: BorderRadius.circular(Spacing.radiusSm),
          color: active ? color.withValues(alpha: 0.08) : context.rwSurfaceElevated,
        ),
        child: Row(children: [
          const SizedBox(width: Spacing.md),
          Icon(Icons.schedule_rounded, size: 18, color: active ? color : context.rwTextSecondary),
          const SizedBox(width: Spacing.sm),
          Expanded(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontFamily: 'Poppins', fontSize: 10, color: context.rwTextSecondary)),
              Text(active ? _fmt(time!) : '—',
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      color: active ? color : context.rwTextSecondary)),
            ],
          )),
          if (onClear != null)
            GestureDetector(
              onTap: onClear,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.close_rounded, size: 16, color: context.rwTextSecondary),
              ),
            )
          else
            Icon(Icons.chevron_right_rounded, color: context.rwTextSecondary, size: 18),
          const SizedBox(width: Spacing.sm),
        ]),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  const _DateField({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: context.rwBorder),
          borderRadius: BorderRadius.circular(Spacing.radiusSm),
          color: context.rwSurfaceElevated,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(value, style: Theme.of(context).textTheme.bodyMedium),
        ]),
      ),
    );
  }
}
