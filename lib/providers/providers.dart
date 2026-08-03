import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/storage_service.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/track_service.dart';
import '../services/offline_queue.dart';
import '../models/track.dart';
import '../models/phase.dart';
import '../models/session.dart';
import '../models/milestone.dart';
import '../models/summary.dart';

// Theme
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier(ref.watch(storageServiceProvider));
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final StorageService _storage;

  ThemeModeNotifier(this._storage) : super(ThemeMode.dark) {
    _load();
  }

  Future<void> _load() async {
    final saved = await _storage.getThemeMode();
    state = saved == 'light' ? ThemeMode.light : ThemeMode.dark;
  }

  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    await _storage.setThemeMode(next == ThemeMode.light ? 'light' : 'dark');
  }
}

// Core services
final storageServiceProvider = Provider((ref) => StorageService());

final apiClientProvider = Provider((ref) {
  final storage = ref.watch(storageServiceProvider);
  return ApiClient(storage);
});

final authServiceProvider = Provider((ref) {
  final client = ref.watch(apiClientProvider);
  final storage = ref.watch(storageServiceProvider);
  return AuthService(client, storage);
});

final trackServiceProvider = Provider((ref) {
  final client = ref.watch(apiClientProvider);
  return TrackService(client);
});

final offlineQueueProvider = Provider((ref) => OfflineQueue());

// Auth state
final authStateProvider = StateNotifierProvider<AuthNotifier, AsyncValue<bool>>((ref) {
  return AuthNotifier(ref.watch(authServiceProvider), ref.watch(storageServiceProvider));
});

class AuthNotifier extends StateNotifier<AsyncValue<bool>> {
  final AuthService _auth;

  AuthNotifier(this._auth, StorageService _) : super(const AsyncValue.loading()) {
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final loggedIn = await _auth.isLoggedIn();
    state = AsyncValue.data(loggedIn);
  }

  Future<void> logout() async {
    await _auth.logout();
    state = const AsyncValue.data(false);
  }

  void setLoggedIn() => state = const AsyncValue.data(true);
}

// Dashboard data
final summaryProvider = StateNotifierProvider<SummaryNotifier, AsyncValue<List<TrackSummary>>>((ref) {
  return SummaryNotifier(ref.watch(trackServiceProvider));
});

class SummaryNotifier extends StateNotifier<AsyncValue<List<TrackSummary>>> {
  final TrackService _service;
  SummaryNotifier(this._service) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final data = await _service.getSummary();
      state = AsyncValue.data(data);
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }

  void optimisticAddMinutes(String trackId, int minutes) {
    state.whenData((list) {
      state = AsyncValue.data(list.map((s) {
        if (s.trackId == trackId) {
          return s.copyWith(loggedHours: s.loggedHours + minutes / 60.0);
        }
        return s;
      }).toList());
    });
  }
}

final tracksProvider = StateNotifierProvider<TracksNotifier, AsyncValue<List<Track>>>((ref) {
  return TracksNotifier(ref.watch(trackServiceProvider));
});

class TracksNotifier extends StateNotifier<AsyncValue<List<Track>>> {
  final TrackService _service;
  TracksNotifier(this._service) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load({bool includeArchived = false}) async {
    state = const AsyncValue.loading();
    try {
      final data = await _service.getTracks(includeArchived: includeArchived);
      state = AsyncValue.data(data);
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }
}

final phasesProvider = StateNotifierProvider<PhasesNotifier, AsyncValue<List<Phase>>>((ref) {
  return PhasesNotifier(ref.watch(trackServiceProvider));
});

class PhasesNotifier extends StateNotifier<AsyncValue<List<Phase>>> {
  final TrackService _service;
  PhasesNotifier(this._service) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final data = await _service.getPhases();
      state = AsyncValue.data(data);
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }

  Future<void> create(Map<String, dynamic> body) async {
    final phase = await _service.createPhase(body);
    state.whenData((list) => state = AsyncValue.data([...list, phase]));
  }

  Future<void> update(String id, Map<String, dynamic> body) async {
    final updated = await _service.updatePhase(id, body);
    state.whenData((list) => state = AsyncValue.data(
      list.map((p) => p.id == id ? updated : p).toList(),
    ));
  }

  Future<void> delete(String id) async {
    await _service.deletePhase(id);
    state.whenData((list) => state = AsyncValue.data(list.where((p) => p.id != id).toList()));
  }
}

// Reminder times (trackId -> "HH:mm") loaded from SharedPreferences
final reminderTimesProvider = FutureProvider<Map<String, String>>((ref) async {
  return ref.watch(storageServiceProvider).getAllReminderTimes();
});

// Per-track sessions and milestones (family providers)
final sessionsProvider = StateNotifierProvider.family<SessionsNotifier, AsyncValue<List<Session>>, String>((ref, trackId) {
  return SessionsNotifier(ref.watch(trackServiceProvider), trackId);
});

class SessionsNotifier extends StateNotifier<AsyncValue<List<Session>>> {
  final TrackService _service;
  final String _trackId;
  SessionsNotifier(this._service, this._trackId) : super(const AsyncValue.loading());

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final data = await _service.getSessions(trackId: _trackId);
      state = AsyncValue.data(data);
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }

  void remove(String sessionId) {
    state.whenData((list) {
      state = AsyncValue.data(list.where((s) => s.id != sessionId).toList());
    });
  }
}

final milestonesProvider = StateNotifierProvider.family<MilestonesNotifier, AsyncValue<List<Milestone>>, String>((ref, trackId) {
  return MilestonesNotifier(ref.watch(trackServiceProvider), trackId);
});

class MilestonesNotifier extends StateNotifier<AsyncValue<List<Milestone>>> {
  final TrackService _service;
  final String _trackId;
  MilestonesNotifier(this._service, this._trackId) : super(const AsyncValue.loading());

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final data = await _service.getMilestones(trackId: _trackId);
      state = AsyncValue.data(data);
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }

  void add(Milestone m) {
    state.whenData((list) => state = AsyncValue.data([m, ...list]));
  }

  void remove(String id) {
    state.whenData((list) => state = AsyncValue.data(list.where((m) => m.id != id).toList()));
  }
}
