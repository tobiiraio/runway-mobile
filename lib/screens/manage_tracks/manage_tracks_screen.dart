import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../providers/providers.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../models/track.dart';

class ManageTracksScreen extends ConsumerStatefulWidget {
  const ManageTracksScreen({super.key});

  @override
  ConsumerState<ManageTracksScreen> createState() => _ManageTracksScreenState();
}

class _ManageTracksScreenState extends ConsumerState<ManageTracksScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) =>
      ref.read(tracksProvider.notifier).load(includeArchived: true));
  }

  Future<void> _toggleActive(Track track) async {
    try {
      await ref.read(trackServiceProvider).updateTrack(track.id, {'active': !track.active});
      ref.read(tracksProvider.notifier).load(includeArchived: true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _deleteTrack(Track track) async {
    try {
      await ref.read(trackServiceProvider).deleteTrack(track.id);
      ref.read(tracksProvider.notifier).load(includeArchived: true);
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: null,
            title: const Text('Cannot delete'),
            content: Text(e.response?.data?['error'] ?? 'This track has sessions.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _toggleActive(track);
                },
                child: const Text('Archive instead'),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tracksAsync = ref.watch(tracksProvider);

    return Scaffold(
      backgroundColor: null,
      appBar: AppBar(title: const Text('Tracks')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/tracks/new'),
        backgroundColor: RunwayColors.brand,
        foregroundColor: Colors.white,
        elevation: 0,
        icon: const Icon(Icons.add),
        label: const Text('New track'),
        shape: const StadiumBorder(),
      ),
      body: tracksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (tracks) {
          if (tracks.isEmpty) {
            return Center(child: Text('No tracks yet.', style: TextStyle(color: context.rwTextSecondary)));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(Spacing.base, Spacing.base, Spacing.base, 100),
            itemCount: tracks.length,
            separatorBuilder: (_, _) => const SizedBox(height: Spacing.sm),
            itemBuilder: (context, i) => _TrackPillRow(
              track: tracks[i],
              onEdit: () => context.push('/tracks/edit/${tracks[i].id}'),
              onToggle: () => _toggleActive(tracks[i]),
              onDelete: () => _deleteTrack(tracks[i]),
            ),
          );
        },
      ),
    );
  }
}

class _TrackPillRow extends StatelessWidget {
  final Track track;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _TrackPillRow({
    required this.track,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  Color get _color => RunwayColors.forTrack(track.title, track.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.rwSurfaceElevated,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: context.rwBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(100),
        child: InkWell(
          borderRadius: BorderRadius.circular(100),
          onTap: onEdit,
          splashColor: _color.withValues(alpha: 0.10),
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 8, top: 10, bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            track.title,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: context.rwTextPrimary,
                            ),
                          ),
                          if (!track.active) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: RunwayColors.accentGray.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: const Text('Archived', style: TextStyle(fontSize: 10, color: RunwayColors.accentGray, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '${track.targetHours.toStringAsFixed(0)}h · ${track.startDate} → ${track.endDate}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    track.active ? Icons.archive_outlined : Icons.unarchive_outlined,
                    color: context.rwTextSecondary, size: 18,
                  ),
                  onPressed: onToggle,
                  visualDensity: VisualDensity.compact,
                  tooltip: track.active ? 'Archive' : 'Unarchive',
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: RunwayColors.accentPink, size: 18),
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete',
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: context.rwTextSecondary),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
