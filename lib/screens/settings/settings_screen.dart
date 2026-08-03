import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../providers/providers.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../models/phase.dart';
import '../../models/track.dart';
import '../../widgets/runway_card.dart';
import '../../widgets/runway_toast.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _archivedExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(tracksProvider.notifier).load(includeArchived: true);
      ref.read(phasesProvider.notifier).load();
    });
  }

  Future<void> _toggleArchive(Track track) async {
    try {
      await ref.read(trackServiceProvider).updateTrack(track.id, {'active': !track.active});
      await ref.read(tracksProvider.notifier).load(includeArchived: true);
      if (mounted) {
        showRunwayToast(context,
          message: track.active ? '${track.title} archived' : '${track.title} restored',
          color: track.active ? RunwayColors.accentYellow : RunwayColors.brand,
          icon: track.active ? Icons.archive_rounded : Icons.unarchive_rounded,
        );
      }
    } catch (_) {
      if (mounted) {
        showRunwayToast(context,
          message: 'Failed to update track',
          color: RunwayColors.accentPink,
          icon: Icons.error_outline_rounded,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final tracksAsync = ref.watch(tracksProvider);
    final phasesAsync = ref.watch(phasesProvider);

    final allTracks = tracksAsync.valueOrNull ?? [];
    final activeTracks = allTracks.where((t) => t.active).toList();
    final archivedTracks = allTracks.where((t) => !t.active).toList();
    final phases = phasesAsync.valueOrNull ?? [];

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Spacing.base, Spacing.base, Spacing.base, 100),
        children: [

          // ── Tracks section ──────────────────────────────────────────
          _SectionLabel('Tracks'),
          if (tracksAsync.isLoading)
            const Padding(
              padding: EdgeInsets.all(Spacing.base),
              child: Center(child: CircularProgressIndicator(color: RunwayColors.brand)),
            )
          else ...[
            ...activeTracks.map((track) => _TrackRow(
              track: track,
              onEdit: () => context.push('/dashboard/edit/${track.id}'),
              onArchive: () => _toggleArchive(track),
            )),
            if (activeTracks.isEmpty)
              _EmptyHint('No active tracks. Add one from the dashboard.'),
          ],

          // Archived collapsed section
          if (archivedTracks.isNotEmpty) ...[
            const SizedBox(height: Spacing.sm),
            GestureDetector(
              onTap: () => setState(() => _archivedExpanded = !_archivedExpanded),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: context.rwSurfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.rwBorder),
                ),
                child: Row(
                  children: [
                    Icon(Icons.archive_rounded, size: 15, color: context.rwTextSecondary),
                    const SizedBox(width: 8),
                    Text('Archived (${archivedTracks.length})',
                        style: TextStyle(
                          fontFamily: RunwayTypography.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: context.rwTextSecondary,
                        )),
                    const Spacer(),
                    AnimatedRotation(
                      turns: _archivedExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: context.rwTextSecondary),
                    ),
                  ],
                ),
              ),
            ),
            if (_archivedExpanded) ...[
              const SizedBox(height: Spacing.sm),
              ...archivedTracks.map((track) => _TrackRow(
                track: track,
                onEdit: () => context.push('/dashboard/edit/${track.id}'),
                onArchive: () => _toggleArchive(track),
                archived: true,
              )),
            ],
          ],

          const SizedBox(height: Spacing.xl),

          // ── Phases section ──────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionLabel('Phases'),
              TextButton.icon(
                onPressed: () => _showPhaseForm(context),
                icon: const Icon(Icons.add_rounded, size: 15),
                label: const Text('New phase'),
                style: TextButton.styleFrom(
                  foregroundColor: RunwayColors.brand,
                  textStyle: TextStyle(
                    fontFamily: RunwayTypography.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (phasesAsync.isLoading)
            const Padding(
              padding: EdgeInsets.all(Spacing.base),
              child: Center(child: CircularProgressIndicator(color: RunwayColors.brand)),
            )
          else if (phases.isEmpty)
            _EmptyHint('No phases yet. Phases define date ranges that override track targets and slots.')
          else
            ...phases.map((phase) => _PhaseRow(
              phase: phase,
              onEdit: () => _showPhaseForm(context, phase: phase),
              onDelete: () => _deletePhase(phase),
            )),

          const SizedBox(height: Spacing.xl),

          // ── Appearance ──────────────────────────────────────────────
          _SectionLabel('Appearance'),
          _TogglePillRow(
            label: 'Dark mode',
            leadingIcon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            value: isDark,
            onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
          ),

          const SizedBox(height: Spacing.lg),

          // ── Account ─────────────────────────────────────────────────
          _SectionLabel('Account'),
          PillRow(
            label: 'Log out',
            leadingIcon: Icons.logout_rounded,
            accentColor: RunwayColors.accentPink,
            onTap: () async {
              await ref.read(authStateProvider.notifier).logout();
              if (context.mounted) context.go('/auth/login');
            },
          ),

          const SizedBox(height: Spacing.xl),
          Center(
            child: Text('Runway v1.0.0', style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }

  Future<void> _deletePhase(phase) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: context.rwSurface,
        title: Text('Delete phase?',
            style: TextStyle(fontFamily: RunwayTypography.fontFamily, color: context.rwTextPrimary)),
        content: Text('This will not affect logged sessions.',
            style: TextStyle(color: context.rwTextSecondary, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: RunwayColors.accentPink)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(phasesProvider.notifier).delete(phase.id);
      if (mounted) showRunwayToast(context, message: 'Phase deleted', color: RunwayColors.accentPink, icon: Icons.delete_outline_rounded);
    } catch (_) {
      if (mounted) showRunwayToast(context, message: 'Failed to delete phase', color: RunwayColors.accentPink, icon: Icons.error_outline_rounded);
    }
  }

  void _showPhaseForm(BuildContext ctx, {Phase? phase}) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PhaseFormSheet(
        phase: phase,
        onSave: (body) async {
          bool success = false;
          try {
            if (phase != null) {
              await ref.read(phasesProvider.notifier).update(phase.id, body);
            } else {
              await ref.read(phasesProvider.notifier).create(body);
            }
            success = true;
          } catch (_) {
            success = false;
          }
          if (!mounted) return;
          showRunwayToast(
            context,
            message: success ? (phase != null ? 'Phase updated' : 'Phase created') : 'Failed to save phase',
            color: success ? RunwayColors.brand : RunwayColors.accentPink,
            icon: success ? Icons.check_circle_rounded : Icons.error_outline_rounded,
          );
        },
      ),
    );
  }
}

// ─── Track Row ────────────────────────────────────────────────────────────────

class _TrackRow extends StatelessWidget {
  final Track track;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final bool archived;

  const _TrackRow({
    required this.track,
    required this.onEdit,
    required this.onArchive,
    this.archived = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = RunwayColors.forTrack(track.title, track.color);
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.rwSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: archived ? context.rwBorder : color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 3, height: 28,
            decoration: BoxDecoration(
              color: archived ? context.rwBorder : color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(track.title,
                    style: TextStyle(
                      fontFamily: RunwayTypography.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: archived ? context.rwTextSecondary : context.rwTextPrimary,
                    )),
                Text('${track.targetHours.toStringAsFixed(0)}h target',
                    style: TextStyle(
                      fontFamily: RunwayTypography.fontFamily,
                      fontSize: 11,
                      color: context.rwTextSecondary,
                    )),
              ],
            ),
          ),
          if (!archived)
            IconButton(
              onPressed: onEdit,
              icon: Icon(Icons.edit_rounded, size: 17, color: context.rwTextSecondary),
              visualDensity: VisualDensity.compact,
              tooltip: 'Edit',
            ),
          IconButton(
            onPressed: onArchive,
            icon: Icon(
              archived ? Icons.unarchive_rounded : Icons.archive_rounded,
              size: 17,
              color: archived ? RunwayColors.brand : context.rwTextSecondary,
            ),
            visualDensity: VisualDensity.compact,
            tooltip: archived ? 'Restore' : 'Archive',
          ),
        ],
      ),
    );
  }
}

// ─── Phase Row ────────────────────────────────────────────────────────────────

class _PhaseRow extends StatelessWidget {
  final Phase phase;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PhaseRow({required this.phase, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final fmt = (String d) => DateFormat('MMM d, yyyy').format(DateTime.parse(d));
    final active = phase.isActive;
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.rwSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? RunwayColors.brand.withValues(alpha: 0.4) : context.rwBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 3, height: 36,
            decoration: BoxDecoration(
              color: active ? RunwayColors.brand : context.rwBorder,
              borderRadius: BorderRadius.circular(2),
              boxShadow: active ? [BoxShadow(color: RunwayColors.brand.withValues(alpha: 0.5), blurRadius: 6)] : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(phase.name,
                        style: TextStyle(
                          fontFamily: RunwayTypography.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: context.rwTextPrimary,
                        )),
                    if (active) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: RunwayColors.brand.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: RunwayColors.brand.withValues(alpha: 0.4)),
                        ),
                        child: Text('ACTIVE',
                            style: TextStyle(
                              fontFamily: RunwayTypography.fontFamily,
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                              color: RunwayColors.brand,
                            )),
                      ),
                    ],
                  ],
                ),
                Text('${fmt(phase.startDate)} – ${fmt(phase.endDate)}',
                    style: TextStyle(
                      fontFamily: RunwayTypography.fontFamily,
                      fontSize: 11,
                      color: context.rwTextSecondary,
                    )),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: Icon(Icons.edit_rounded, size: 17, color: context.rwTextSecondary),
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline_rounded, size: 17, color: RunwayColors.accentPink.withValues(alpha: 0.7)),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

// ─── Phase Form Sheet ────────────────────────────────────────────────────────

class _PhaseFormSheet extends StatefulWidget {
  final Phase? phase;
  final Future<void> Function(Map<String, dynamic> body) onSave;

  const _PhaseFormSheet({this.phase, required this.onSave});

  @override
  State<_PhaseFormSheet> createState() => _PhaseFormSheetState();
}

class _PhaseFormSheetState extends State<_PhaseFormSheet> {
  late TextEditingController _nameCtrl;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.phase?.name ?? '');
    if (widget.phase != null) {
      _startDate = DateTime.parse(widget.phase!.startDate);
      _endDate = DateTime.parse(widget.phase!.endDate);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final initial = isStart ? (_startDate ?? DateTime.now()) : (_endDate ?? DateTime.now().add(const Duration(days: 30)));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.dark(primary: RunwayColors.brand),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) { _startDate = picked; } else { _endDate = picked; }
    });
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty || _startDate == null || _endDate == null) return;
    if (!_endDate!.isAfter(_startDate!)) {
      showRunwayToast(context, message: 'End date must be after start date', color: RunwayColors.accentPink, icon: Icons.error_outline_rounded);
      return;
    }
    setState(() => _saving = true);
    await widget.onSave({
      'name': name,
      'startDate': DateFormat('yyyy-MM-dd').format(_startDate!),
      'endDate': DateFormat('yyyy-MM-dd').format(_endDate!),
    });
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('MMM d, yyyy');
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: context.rwSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: context.rwBorder)),
        ),
        padding: EdgeInsets.fromLTRB(
          Spacing.base, Spacing.base, Spacing.base,
          MediaQuery.of(context).padding.bottom + Spacing.base,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36, height: 4,
                decoration: BoxDecoration(color: context.rwBorder, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: Spacing.base),
            Text(widget.phase != null ? 'Edit Phase' : 'New Phase',
                style: TextStyle(
                  fontFamily: RunwayTypography.fontFamily,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: context.rwTextPrimary,
                )),
            const SizedBox(height: Spacing.base),
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              style: TextStyle(color: context.rwTextPrimary, fontFamily: RunwayTypography.fontFamily),
              decoration: InputDecoration(
                labelText: 'Phase name',
                labelStyle: TextStyle(color: context.rwTextSecondary),
                filled: true,
                fillColor: context.rwSurfaceElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.rwBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.rwBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: RunwayColors.brand),
                ),
              ),
            ),
            const SizedBox(height: Spacing.base),
            Row(
              children: [
                Expanded(
                  child: _DateButton(
                    label: 'Start date',
                    value: _startDate != null ? fmt.format(_startDate!) : null,
                    onTap: () => _pickDate(true),
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: _DateButton(
                    label: 'End date',
                    value: _endDate != null ? fmt.format(_endDate!) : null,
                    onTap: () => _pickDate(false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: RunwayColors.brand,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(widget.phase != null ? 'Update phase' : 'Create phase',
                        style: TextStyle(fontFamily: RunwayTypography.fontFamily, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback onTap;

  const _DateButton({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: context.rwSurfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: value != null ? RunwayColors.brand.withValues(alpha: 0.4) : context.rwBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                  fontFamily: RunwayTypography.fontFamily,
                  fontSize: 10,
                  color: context.rwTextSecondary,
                  letterSpacing: 0.5,
                )),
            const SizedBox(height: 2),
            Text(
              value ?? 'Select',
              style: TextStyle(
                fontFamily: RunwayTypography.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: value != null ? context.rwTextPrimary : context.rwTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shared helpers ───────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: Spacing.sm),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontFamily: RunwayTypography.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: context.rwTextSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;
  const _EmptyHint(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.base, horizontal: 4),
      child: Text(text,
          style: TextStyle(
            fontFamily: RunwayTypography.fontFamily,
            fontSize: 12,
            color: context.rwTextSecondary,
          )),
    );
  }
}

class _TogglePillRow extends StatelessWidget {
  final String label;
  final IconData leadingIcon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _TogglePillRow({
    required this.label,
    required this.leadingIcon,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.rwSurfaceElevated,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: context.rwBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Row(
          children: [
            Icon(leadingIcon, size: 18, color: RunwayColors.brand),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: RunwayColors.brand,
              activeTrackColor: RunwayColors.brandGlow,
            ),
          ],
        ),
      ),
    );
  }
}
