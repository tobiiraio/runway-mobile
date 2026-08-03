import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../providers/providers.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../models/milestone.dart';
import '../../widgets/runway_card.dart';
import '../../widgets/energy_rating_picker.dart';
import '../../widgets/buttons.dart';

class TrackDetailScreen extends ConsumerStatefulWidget {
  final String trackId;
  const TrackDetailScreen({super.key, required this.trackId});

  @override
  ConsumerState<TrackDetailScreen> createState() => _TrackDetailScreenState();
}

class _TrackDetailScreenState extends ConsumerState<TrackDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(sessionsProvider(widget.trackId).notifier).load();
      ref.read(milestonesProvider(widget.trackId).notifier).load();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  String get _trackTitle {
    final tracks = ref.read(tracksProvider).valueOrNull ?? [];
    return tracks.firstWhere((t) => t.id == widget.trackId, orElse: () => tracks.first).title;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.rwSurfaceAlt,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: Text(
          _trackTitle,
          style: TextStyle(
            fontFamily: RunwayTypography.fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            color: RunwayColors.brand,
            onPressed: () => context.push('/dashboard/edit/${widget.trackId}'),
            tooltip: 'Edit track',
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: RunwayColors.brand,
          indicatorWeight: 2,
          labelStyle: TextStyle(
            fontFamily: RunwayTypography.fontFamily,
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: RunwayColors.brand,
          ),
          unselectedLabelStyle: TextStyle(
            fontFamily: RunwayTypography.fontFamily,
            fontWeight: FontWeight.w400,
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.4),
          ),
          labelColor: RunwayColors.brand,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.4),
          tabs: const [Tab(text: 'Sessions'), Tab(text: 'Milestones')],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _SessionsTab(trackId: widget.trackId),
          _MilestonesTab(trackId: widget.trackId),
        ],
      ),
    );
  }
}

// ─── Sessions Tab ─────────────────────────────────────────────────────────────

class _SessionsTab extends ConsumerWidget {
  final String trackId;
  const _SessionsTab({required this.trackId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(sessionsProvider(trackId));

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator(color: RunwayColors.brand)),
      error: (e, _) => Center(child: Text('$e')),
      data: (sessions) {
        if (sessions.isEmpty) {
          return Center(
            child: Text(
              'No sessions logged yet.',
              style: TextStyle(
                fontFamily: RunwayTypography.fontFamily,
                fontSize: 14,
                color: context.rwTextSecondary,
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(Spacing.base),
          itemCount: sessions.length,
          separatorBuilder: (_, _) => const SizedBox(height: Spacing.sm),
          itemBuilder: (context, i) {
            final s = sessions[i];
            return Dismissible(
              key: Key(s.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: Spacing.base),
                decoration: BoxDecoration(
                  color: RunwayColors.accentPink.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(Spacing.radiusLg),
                ),
                child: const Icon(Icons.delete_outline, color: RunwayColors.accentPink),
              ),
              confirmDismiss: (_) async {
                try {
                  await ref.read(trackServiceProvider).deleteSession(s.id);
                  ref.read(sessionsProvider(trackId).notifier).remove(s.id);
                  return true;
                } catch (_) {
                  return false;
                }
              },
              child: RunwayCard(
                child: Row(
                  children: [
                    // Bold minutes left
                    Text(
                      '${s.minutes}m',
                      style: TextStyle(
                        fontFamily: RunwayTypography.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.rwTextPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        s.date,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: RunwayTypography.fontFamily,
                          fontSize: 13,
                          color: context.rwTextSecondary,
                        ),
                      ),
                    ),
                    // Hours right
                    Text(
                      '${(s.minutes / 60).toStringAsFixed(1)}h',
                      style: TextStyle(
                        fontFamily: RunwayTypography.fontFamily,
                        fontSize: 13,
                        color: context.rwTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ─── Milestones Tab ───────────────────────────────────────────────────────────

class _MilestonesTab extends ConsumerWidget {
  final String trackId;
  const _MilestonesTab({required this.trackId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(milestonesProvider(trackId));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.base, Spacing.base, Spacing.base, 0),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add milestone'),
              onPressed: () => _showAddMilestone(context, ref),
            ),
          ),
        ),
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator(color: RunwayColors.brand)),
            error: (e, _) => Center(child: Text('$e')),
            data: (milestones) {
              if (milestones.isEmpty) {
                return Center(
                  child: Text(
                    'No milestones yet.',
                    style: TextStyle(
                      fontFamily: RunwayTypography.fontFamily,
                      fontSize: 14,
                      color: context.rwTextSecondary,
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(Spacing.base),
                itemCount: milestones.length,
                separatorBuilder: (_, _) => const SizedBox(height: Spacing.sm),
                itemBuilder: (context, i) => _MilestoneCard(milestone: milestones[i], trackId: trackId),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAddMilestone(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.rwSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Spacing.radiusLg)),
      ),
      builder: (_) => _AddMilestoneSheet(trackId: trackId, ref: ref),
    );
  }
}

// ─── Milestone Card ───────────────────────────────────────────────────────────

class _MilestoneCard extends ConsumerWidget {
  final Milestone milestone;
  final String trackId;

  const _MilestoneCard({required this.milestone, required this.trackId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: Key(milestone.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: Spacing.base),
        decoration: BoxDecoration(
          color: RunwayColors.accentPink.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(Spacing.radiusLg),
        ),
        child: const Icon(Icons.delete_outline, color: RunwayColors.accentPink),
      ),
      confirmDismiss: (_) async {
        try {
          await ref.read(trackServiceProvider).deleteMilestone(milestone.id);
          ref.read(milestonesProvider(trackId).notifier).remove(milestone.id);
          return true;
        } catch (_) {
          return false;
        }
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: context.rwCardGradient,
          borderRadius: BorderRadius.circular(Spacing.radiusLg),
          border: Border.all(color: context.rwBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: context.isDark ? 0.3 : 0.06),
              offset: const Offset(0, 4),
              blurRadius: 16,
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left accent border in brand purple
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: RunwayColors.brand,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(Spacing.radiusLg),
                    bottomLeft: Radius.circular(Spacing.radiusLg),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.base),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Date top-right + energy dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const SizedBox.shrink(),
                          Row(
                            children: [
                              if (milestone.energyRating != null) ...[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(5, (i) => Container(
                                    width: 7,
                                    height: 7,
                                    margin: const EdgeInsets.only(left: 3),
                                    decoration: BoxDecoration(
                                      color: i < milestone.energyRating!
                                          ? RunwayColors.accentGreen
                                          : context.rwBorder,
                                      shape: BoxShape.circle,
                                    ),
                                  )),
                                ),
                                const SizedBox(width: Spacing.sm),
                              ],
                              Text(
                                milestone.date,
                                style: TextStyle(
                                  fontFamily: RunwayTypography.fontFamily,
                                  fontSize: 11,
                                  color: context.rwTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: Spacing.xs),
                      // Note body
                      Text(
                        milestone.note,
                        style: TextStyle(
                          fontFamily: RunwayTypography.fontFamily,
                          fontSize: 14,
                          color: context.rwTextPrimary,
                        ),
                      ),
                    ],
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

// ─── Add Milestone Sheet ──────────────────────────────────────────────────────

class _AddMilestoneSheet extends StatefulWidget {
  final String trackId;
  final WidgetRef ref;

  const _AddMilestoneSheet({required this.trackId, required this.ref});

  @override
  State<_AddMilestoneSheet> createState() => _AddMilestoneSheetState();
}

class _AddMilestoneSheetState extends State<_AddMilestoneSheet> {
  final _noteController = TextEditingController();
  String _date = DateFormat('yyyy-MM-dd').format(DateTime.now());
  int? _energyRating;
  bool _loading = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_noteController.text.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      final m = await widget.ref.read(trackServiceProvider).createMilestone({
        'trackId': widget.trackId,
        'date': _date,
        'note': _noteController.text.trim(),
        if (_energyRating != null) 'energyRating': _energyRating,
      });
      widget.ref.read(milestonesProvider(widget.trackId).notifier).add(m);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Spacing.base, Spacing.base, Spacing.base,
        MediaQuery.of(context).viewInsets.bottom + Spacing.base,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Add milestone', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: Spacing.base),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
              );
              if (picked != null) setState(() => _date = DateFormat('yyyy-MM-dd').format(picked));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.base, vertical: Spacing.md),
              decoration: BoxDecoration(
                border: Border.all(color: context.rwBorder),
                borderRadius: BorderRadius.circular(Spacing.radiusSm),
                color: context.rwSurfaceElevated,
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 16, color: context.rwTextSecondary),
                  const SizedBox(width: Spacing.sm),
                  Text(_date, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ),
          const SizedBox(height: Spacing.md),
          TextField(
            controller: _noteController,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Note', alignLabelWithHint: true),
          ),
          const SizedBox(height: Spacing.md),
          Text('Energy rating (optional)', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: Spacing.sm),
          EnergyRatingPicker(value: _energyRating, onChanged: (v) => setState(() => _energyRating = v)),
          const SizedBox(height: Spacing.lg),
          PrimaryButton(label: 'Save milestone', loading: _loading, onPressed: _submit),
        ],
      ),
    );
  }
}
