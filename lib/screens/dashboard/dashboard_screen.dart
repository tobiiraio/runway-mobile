import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import '../../providers/providers.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../models/summary.dart';
import '../../models/track.dart';
import '../../models/phase.dart';
import '../../services/offline_queue.dart';
import '../../services/sound_service.dart';
import '../../widgets/runway_toast.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  // null = "All" tab, otherwise the selected phase id
  String? _selectedPhaseId;
  bool _tabAutoSelected = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await Future.wait([
      ref.read(summaryProvider.notifier).load(),
      ref.read(tracksProvider.notifier).load(),
      ref.read(phasesProvider.notifier).load(),
    ]);
    // Auto-select the active phase once on first load
    if (!_tabAutoSelected && mounted) {
      final phases = ref.read(phasesProvider).valueOrNull ?? [];
      final active = phases.where((p) => p.isActive).firstOrNull;
      if (active != null) {
        setState(() {
          _selectedPhaseId = active.id;
          _tabAutoSelected = true;
        });
      }
    }
  }

  Future<void> _quickLog(String trackId, int minutes, String trackTitle, Color color, {String? notes}) async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    ref.read(summaryProvider.notifier).optimisticAddMinutes(trackId, minutes);
    SoundService.playLog();
    final label = minutes < 60 ? '${minutes}m' : '${(minutes / 60).toStringAsFixed(1)}h';
    if (mounted) {
      showRunwayToast(context,
        message: '+$label logged on $trackTitle',
        color: color,
        icon: Icons.bolt_rounded,
      );
    }
    try {
      await ref.read(trackServiceProvider).createSession(trackId, minutes, today, notes: notes);
      await ref.read(summaryProvider.notifier).load();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionError || e.type == DioExceptionType.unknown) {
        await ref.read(offlineQueueProvider).enqueue(
          PendingSession(trackId: trackId, minutes: minutes, date: today),
        );
        if (mounted) {
          showRunwayToast(context,
            message: 'Offline — session queued',
            color: RunwayColors.accentYellow,
            icon: Icons.cloud_off_rounded,
          );
        }
      } else {
        await ref.read(summaryProvider.notifier).load();
      }
    }
  }

  void _showQuickLog(BuildContext context, TrackSummary summary, Color color) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QuickLogSheet(
        summary: summary,
        color: color,
        onLog: (minutes, notes) async {
          Navigator.pop(context);
          await _quickLog(summary.trackId, minutes, summary.title, color, notes: notes);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(summaryProvider);
    final tracksAsync = ref.watch(tracksProvider);
    final phasesAsync = ref.watch(phasesProvider);
    final tracks = tracksAsync.valueOrNull ?? [];
    final phases = phasesAsync.valueOrNull ?? [];

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/dashboard/new'),
        backgroundColor: RunwayColors.brand,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded),
      ),
      body: Builder(builder: (context) {
        if (summaryAsync.isLoading) {
          return const Center(child: CircularProgressIndicator(color: RunwayColors.brand));
        }
        if (summaryAsync.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(Spacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 40, color: RunwayColors.accentPink),
                  const SizedBox(height: Spacing.md),
                  Text('${summaryAsync.error}',
                      style: TextStyle(color: context.rwTextSecondary, fontSize: 13),
                      textAlign: TextAlign.center),
                  const SizedBox(height: Spacing.base),
                  ElevatedButton(onPressed: _load, child: const Text('Retry')),
                ],
              ),
            ),
          );
        }

        final summaryList = summaryAsync.valueOrNull ?? [];

        if (summaryList.isEmpty) {
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _DashboardHeader(summaries: summaryList)),
              SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.flight_takeoff, size: 48,
                            color: RunwayColors.brand.withValues(alpha: 0.5)),
                        const SizedBox(height: Spacing.base),
                        Text('No tracks yet.',
                            style: TextStyle(fontFamily: RunwayTypography.fontFamily,
                                fontSize: 20, fontWeight: FontWeight.w700,
                                color: context.rwTextPrimary)),
                        const SizedBox(height: Spacing.sm),
                        Text('Start your journey — add a track.',
                            style: TextStyle(color: context.rwTextSecondary, fontSize: 13)),
                        const SizedBox(height: Spacing.lg),
                        ElevatedButton(
                            onPressed: () => context.push('/dashboard/new'),
                            child: const Text('Add a track')),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        // Filter summaries by selected phase
        final filteredSummaries = _selectedPhaseId == null
            ? summaryList
            : summaryList.where((s) {
                final track = tracks.firstWhere(
                  (t) => t.id == s.trackId,
                  orElse: () => Track(
                    id: s.trackId, userId: '', title: s.title,
                    targetHours: s.target, startDate: '', endDate: '',
                    rateSchedule: [], active: true, createdAt: DateTime.now(),
                  ),
                );
                return track.phases.any((p) => p.phaseId == _selectedPhaseId);
              }).toList();

        return RefreshIndicator(
          onRefresh: _load,
          color: RunwayColors.brand,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _DashboardHeader(summaries: summaryList)),

              // Phase tab bar (only if phases exist)
              if (phases.isNotEmpty)
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _PhaseTabBarDelegate(
                    phases: phases,
                    selectedPhaseId: _selectedPhaseId,
                    onSelect: (id) => setState(() => _selectedPhaseId = id),
                  ),
                ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                    Spacing.base, Spacing.base, Spacing.base, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      final s = filteredSummaries[i];
                      final track = tracks.firstWhere(
                        (t) => t.id == s.trackId,
                        orElse: () => Track(
                          id: s.trackId, userId: '', title: s.title,
                          targetHours: s.target, startDate: '', endDate: '',
                          rateSchedule: [], active: true, createdAt: DateTime.now(),
                        ),
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: Spacing.md),
                        child: _TrackCard(
                          summary: s,
                          track: track,
                          onTap: () => GoRouter.of(context)
                              .push('/dashboard/track/${track.id}'),
                          onLogTap: () => _showQuickLog(context, s, RunwayColors.forTrack(s.title, track.color)),
                        ),
                      );
                    },
                    childCount: filteredSummaries.length,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

// ─── Phase Tab Bar ────────────────────────────────────────────────────────────

class _PhaseTabBarDelegate extends SliverPersistentHeaderDelegate {
  final List<Phase> phases;
  final String? selectedPhaseId;
  final void Function(String? id) onSelect;

  const _PhaseTabBarDelegate({
    required this.phases,
    required this.selectedPhaseId,
    required this.onSelect,
  });

  @override
  double get minExtent => 48;
  @override
  double get maxExtent => 48;

  @override
  bool shouldRebuild(_PhaseTabBarDelegate old) =>
      old.selectedPhaseId != selectedPhaseId || old.phases.length != phases.length;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: const Color(0xFF09080E),
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Spacing.base, vertical: 8),
        children: [
          _PhaseTab(label: 'All', selected: selectedPhaseId == null, active: false, onTap: () => onSelect(null)),
          ...phases.map((p) => _PhaseTab(
            label: p.name,
            selected: selectedPhaseId == p.id,
            active: p.isActive,
            onTap: () => onSelect(p.id),
          )),
        ],
      ),
    );
  }
}

class _PhaseTab extends StatelessWidget {
  final String label;
  final bool selected;
  final bool active;
  final VoidCallback onTap;

  const _PhaseTab({required this.label, required this.selected, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = active ? RunwayColors.brand : context.rwTextSecondary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected
              ? (active ? RunwayColors.brand.withValues(alpha: 0.15) : context.rwSurfaceElevated)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? (active ? RunwayColors.brand.withValues(alpha: 0.5) : context.rwBorder)
                : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (active && selected) ...[
              Container(
                width: 6, height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: RunwayColors.brand,
                  boxShadow: [BoxShadow(color: RunwayColors.brand.withValues(alpha: 0.7), blurRadius: 4)],
                ),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: RunwayTypography.fontFamily,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? (active ? RunwayColors.brand : context.rwTextPrimary) : color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Dashboard Header ─────────────────────────────────────────────────────────

class _DashboardHeader extends StatelessWidget {
  final List<TrackSummary> summaries;
  const _DashboardHeader({required this.summaries});

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // Compute live stats from summaries
    double weekHours = 0;
    int doneToday = 0;
    int onPace = 0;
    int total = summaries.length;

    for (final s in summaries) {
      // Hours logged today
      final todayMins = s.todaySessions.fold<int>(0, (sum, ts) => sum + ts.minutes);
      weekHours += todayMins / 60;

      if (s.lastSessionDate == today) doneToday++;

      // On pace: logged >= 80% of (target / total days) * days elapsed
      if (s.target > 0) {
        final pace = s.loggedHours / s.target;
        if (pace >= 0.8) onPace++;
      }
    }

    // Next upcoming slot
    TrackSummary? nextUp;
    int nextUpMins = 9999;
    final now = TimeOfDay.now();
    final nowMins = now.hour * 60 + now.minute;
    for (final s in summaries) {
      if (s.slotStart == null) continue;
      final parts = s.slotStart!.split(':');
      final slotMins = int.parse(parts[0]) * 60 + int.parse(parts[1]);
      if (slotMins > nowMins && slotMins < nextUpMins) {
        nextUp = s;
        nextUpMins = slotMins;
      }
    }

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF09080E),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top bar: wordmark + date ──
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.base, Spacing.md, Spacing.base, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 6, height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: RunwayColors.brand,
                          boxShadow: [BoxShadow(color: RunwayColors.brand.withValues(alpha: 0.8), blurRadius: 8, spreadRadius: 1)],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('RUNWAY',
                          style: TextStyle(
                            fontFamily: RunwayTypography.fontFamily,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 5,
                            color: Colors.white.withValues(alpha: 0.9),
                          )),
                    ],
                  ),
                  Text(DateFormat('EEE, MMM d').format(DateTime.now()).toUpperCase(),
                      style: TextStyle(
                        fontFamily: RunwayTypography.fontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                        color: Colors.white.withValues(alpha: 0.3),
                      )),
                ],
              ),
            ),

            const SizedBox(height: Spacing.lg),

            // ── Live stats row ──
            if (total > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.base),
                child: Row(
                  children: [
                    _StatCell(
                      value: weekHours.toStringAsFixed(1),
                      unit: 'h today',
                      icon: Icons.bolt_rounded,
                      color: RunwayColors.brand,
                    ),
                    const SizedBox(width: Spacing.sm),
                    _StatCell(
                      value: '$doneToday / $total',
                      unit: 'done today',
                      icon: Icons.check_circle_outline_rounded,
                      color: const Color(0xFF2EB67D),
                    ),
                    const SizedBox(width: Spacing.sm),
                    _StatCell(
                      value: '$onPace / $total',
                      unit: 'on pace',
                      icon: Icons.trending_up_rounded,
                      color: const Color(0xFF36C5F0),
                    ),
                  ],
                ),
              ),

            // ── Next session indicator ──
            if (nextUp != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(Spacing.base, Spacing.sm, Spacing.base, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_forward_ios_rounded, size: 9, color: RunwayColors.brand),
                      const SizedBox(width: 6),
                      Text('NEXT  ',
                          style: TextStyle(
                            fontFamily: RunwayTypography.fontFamily,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                            color: RunwayColors.brand,
                          )),
                      Text(nextUp.title,
                          style: TextStyle(
                            fontFamily: RunwayTypography.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.7),
                          )),
                      Text('  at ${_formatTime(nextUp.slotStart!)}',
                          style: TextStyle(
                            fontFamily: RunwayTypography.fontFamily,
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.35),
                          )),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: Spacing.base),

            // ── Thin accent divider ──
            Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  RunwayColors.brand.withValues(alpha: 0.0),
                  RunwayColors.brand.withValues(alpha: 0.35),
                  RunwayColors.brand.withValues(alpha: 0.0),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String value;
  final String unit;
  final IconData icon;
  final Color color;

  const _StatCell({required this.value, required this.unit, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 11, color: color),
                const SizedBox(width: 4),
                Text(unit.toUpperCase(),
                    style: TextStyle(
                      fontFamily: RunwayTypography.fontFamily,
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: color.withValues(alpha: 0.7),
                    )),
              ],
            ),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                  fontFamily: RunwayTypography.fontFamily,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white.withValues(alpha: 0.92),
                  height: 1,
                )),
          ],
        ),
      ),
    );
  }
}

// ─── Track Card ───────────────────────────────────────────────────────────────

class _TrackCard extends StatefulWidget {
  final TrackSummary summary;
  final Track track;
  final VoidCallback onTap;
  final VoidCallback onLogTap;

  const _TrackCard({
    required this.summary,
    required this.track,
    required this.onTap,
    required this.onLogTap,
  });

  @override
  State<_TrackCard> createState() => _TrackCardState();
}

class _TrackCardState extends State<_TrackCard> {
  bool _calendarOpen = false;

  TrackSummary get summary => widget.summary;
  Track get track => widget.track;

  @override
  Widget build(BuildContext context) {
    final color = RunwayColors.forTrack(summary.title, track.color);
    final progress =
        summary.target > 0 ? (summary.loggedHours / summary.target).clamp(0.0, 1.0) : 0.0;
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final doneToday = summary.lastSessionDate == today;
    final pct = (progress * 100).toStringAsFixed(0);

    return Container(
        padding: const EdgeInsets.all(Spacing.base),
        decoration: BoxDecoration(
          color: context.rwSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.rwBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: context.isDark ? 0.3 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Row 1: title + % + log button (tappable for detail) ──
            GestureDetector(
              onTap: widget.onTap,
              child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 3, height: 32,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6)],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(summary.title,
                      style: TextStyle(
                        fontFamily: RunwayTypography.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.rwTextPrimary,
                      )),
                ),
                Text('$pct%',
                    style: TextStyle(
                      fontFamily: RunwayTypography.fontFamily,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: color,
                    )),
                const SizedBox(width: Spacing.sm),
                GestureDetector(
                  onTap: widget.onLogTap,
                  child: Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.12),
                      border: Border.all(color: color.withValues(alpha: 0.3)),
                    ),
                    child: Icon(Icons.add_rounded, size: 16, color: color),
                  ),
                ),
              ],
            ),
            ), // GestureDetector
            const SizedBox(height: 5),

            // ── Time slot label ──
            if (summary.slotStart != null)
              Row(children: [
                Icon(Icons.schedule_rounded, size: 11, color: context.rwTextSecondary),
                const SizedBox(width: 4),
                Text(
                  summary.slotEnd != null
                      ? '${_formatTime(summary.slotStart!)} – ${_formatTime(summary.slotEnd!)}'
                      : _formatTime(summary.slotStart!),
                  style: TextStyle(
                    fontFamily: RunwayTypography.fontFamily,
                    fontSize: 11,
                    color: context.rwTextSecondary,
                  ),
                ),
                if (doneToday) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.check_circle_rounded, size: 11, color: color),
                  const SizedBox(width: 3),
                  Text('Done', style: TextStyle(fontFamily: RunwayTypography.fontFamily, fontSize: 11, fontWeight: FontWeight.w600, color: color)),
                ],
              ]),
            const SizedBox(height: Spacing.sm),

            // ── Progress bar (full width, hours inside) ──
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 28,
                    backgroundColor: context.rwBorder,
                    valueColor: AlwaysStoppedAnimation<Color>(color.withValues(alpha: 0.8)),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '${summary.loggedHours.toStringAsFixed(1)}h logged',
                          style: TextStyle(
                            fontFamily: RunwayTypography.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.95),
                          ),
                        ),
                        Text(
                          '${(summary.target - summary.loggedHours).clamp(0, summary.target).toStringAsFixed(1)}h left',
                          style: TextStyle(
                            fontFamily: RunwayTypography.fontFamily,
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacing.sm),

            // ── Calendar accordion toggle ──
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _calendarOpen = !_calendarOpen),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(top: 8),
                width: double.infinity,
                height: 28,
                decoration: BoxDecoration(
                  color: _calendarOpen
                      ? color.withValues(alpha: 0.08)
                      : Colors.transparent,
                  border: Border(
                    top: BorderSide(
                      color: _calendarOpen
                          ? color.withValues(alpha: 0.5)
                          : context.rwBorder,
                      width: 1,
                    ),
                  ),
                  boxShadow: _calendarOpen
                      ? [BoxShadow(color: color.withValues(alpha: 0.12), blurRadius: 10, offset: const Offset(0, -2))]
                      : null,
                ),
                child: Center(
                  child: AnimatedRotation(
                    turns: _calendarOpen ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    child: CustomPaint(
                      size: const Size(36, 12),
                      painter: _ChevronPainter(
                        color: _calendarOpen ? color : context.rwTextSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_calendarOpen) ...[
              const SizedBox(height: Spacing.sm),
              _SessionGrid(sessionDates: summary.sessionDates, color: color),
            ],
          ],
        ),
    );
  }
}

// ─── Chevron Painter ─────────────────────────────────────────────────────────

class _ChevronPainter extends CustomPainter {
  final Color color;
  const _ChevronPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final half = size.width / 2;
    final gap = size.height * 0.28;
    final drop = size.height * 0.36;

    // First V
    canvas.drawPath(
      Path()
        ..moveTo(cx - half, gap - drop)
        ..lineTo(cx, gap + drop)
        ..lineTo(cx + half, gap - drop),
      paint,
    );
    // Second V (below)
    canvas.drawPath(
      Path()
        ..moveTo(cx - half, gap + drop * 0.6)
        ..lineTo(cx, gap + drop * 2.2)
        ..lineTo(cx + half, gap + drop * 0.6),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ChevronPainter old) => old.color != color;
}

// ─── Session Grid ─────────────────────────────────────────────────────────────

class _SessionGrid extends StatelessWidget {
  final List<String> sessionDates;
  final Color color;
  const _SessionGrid({required this.sessionDates, required this.color});

  @override
  Widget build(BuildContext context) {
    final loggedSet = sessionDates.toSet();
    final today = DateTime.now();
    // Build 35 days ending today, oldest first
    final days = List.generate(35, (i) {
      return today.subtract(Duration(days: 34 - i));
    });
    const dayLabels = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

    return LayoutBuilder(builder: (context, constraints) {
      final cellW = (constraints.maxWidth - 6 * 4) / 7;
      final cellH = cellW * 1.15;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day-of-week header
          Row(
            children: List.generate(7, (i) => SizedBox(
              width: cellW + (i < 6 ? 4 : 0),
              child: Center(
                child: Text(dayLabels[i],
                  style: TextStyle(
                    fontFamily: RunwayTypography.fontFamily,
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: context.rwTextSecondary,
                  )),
              ),
            )),
          ),
          const SizedBox(height: 6),
          // 5 rows × 7 cols
          ...List.generate(5, (row) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: List.generate(7, (col) {
                final idx = row * 7 + col;
                final day = days[idx];
                final dateStr = DateFormat('yyyy-MM-dd').format(day);
                final logged = loggedSet.contains(dateStr);
                final isToday = dateStr == DateFormat('yyyy-MM-dd').format(today);
                final dayNum = day.day.toString();

                return Padding(
                  padding: EdgeInsets.only(right: col < 6 ? 4 : 0),
                  child: Container(
                    width: cellW,
                    height: cellH,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: logged
                          ? color.withValues(alpha: 0.85)
                          : isToday
                              ? color.withValues(alpha: 0.1)
                              : context.rwSurfaceElevated,
                      border: Border.all(
                        color: isToday
                            ? color
                            : logged
                                ? color.withValues(alpha: 0.4)
                                : context.rwBorder,
                        width: isToday ? 1.5 : 1,
                      ),
                      boxShadow: logged
                          ? [BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 4)]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          dayNum,
                          style: TextStyle(
                            fontFamily: RunwayTypography.fontFamily,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: logged
                                ? Colors.white
                                : isToday
                                    ? color
                                    : context.rwTextSecondary,
                          ),
                        ),
                        if (logged)
                          Icon(Icons.check_rounded, size: 8, color: Colors.white.withValues(alpha: 0.9)),
                      ],
                    ),
                  ),
                );
              }),
            ),
          )),
        ],
      );
    });
  }
}

String _formatTime(String hhmm) {
  final parts = hhmm.split(':');
  final h = int.parse(parts[0]);
  final m = int.parse(parts[1]);
  final suffix = h < 12 ? 'AM' : 'PM';
  final hour = h % 12 == 0 ? 12 : h % 12;
  final min = m.toString().padLeft(2, '0');
  return '$hour:$min $suffix';
}

// ─── Quick Log Sheet ──────────────────────────────────────────────────────────

class _QuickLogSheet extends StatefulWidget {
  final TrackSummary summary;
  final Color color;
  final Future<void> Function(int minutes, String? notes) onLog;

  const _QuickLogSheet(
      {required this.summary, required this.color, required this.onLog});

  @override
  State<_QuickLogSheet> createState() => _QuickLogSheetState();
}

class _QuickLogSheetState extends State<_QuickLogSheet> {
  final _notesCtrl = TextEditingController();
  int? _selectedMinutes;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    final summary = widget.summary;
    final options = [
      (15, '+15 min'),
      (30, '+30 min'),
      (45, '+45 min'),
      (60, '+1 hour'),
      (90, '+1.5 hours'),
      (120, '+2 hours'),
    ];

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
          MediaQuery.of(context).padding.bottom + Spacing.base),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: context.rwBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: Spacing.base),
          Row(
            children: [
              Container(
                width: 3, height: 20,
                decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(2),
                  boxShadow: [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6)],
                ),
              ),
              const SizedBox(width: 10),
              Text('Log time — ${summary.title}',
                  style: TextStyle(
                    fontFamily: RunwayTypography.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: context.rwTextPrimary,
                  )),
            ],
          ),
          const SizedBox(height: Spacing.base),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: Spacing.sm,
            crossAxisSpacing: Spacing.sm,
            childAspectRatio: 2.4,
            children: options.map((opt) {
              final selected = _selectedMinutes == opt.$1;
              return GestureDetector(
                onTap: () => setState(() => _selectedMinutes = opt.$1),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected ? color.withValues(alpha: 0.2) : color.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: selected ? color : color.withValues(alpha: 0.25), width: selected ? 1.5 : 1),
                  ),
                  child: Center(
                    child: Text(opt.$2,
                        style: TextStyle(
                          fontFamily: RunwayTypography.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected ? color : color.withValues(alpha: 0.7),
                        )),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: Spacing.base),
          // Notes field
          TextField(
            controller: _notesCtrl,
            style: TextStyle(color: context.rwTextPrimary, fontFamily: RunwayTypography.fontFamily, fontSize: 14),
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'Add a note (optional)',
              hintStyle: TextStyle(color: context.rwTextSecondary, fontSize: 13),
              filled: true,
              fillColor: context.rwSurfaceElevated,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: context.rwBorder)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: context.rwBorder)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: color.withValues(alpha: 0.6))),
            ),
          ),
          const SizedBox(height: Spacing.base),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selectedMinutes == null ? null : () => widget.onLog(_selectedMinutes!, _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                disabledBackgroundColor: color.withValues(alpha: 0.3),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                _selectedMinutes == null ? 'Select duration' : 'Log session',
                style: TextStyle(fontFamily: RunwayTypography.fontFamily, fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    ));
  }
}
