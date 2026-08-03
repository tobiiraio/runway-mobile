import '../models/track.dart';
import '../models/phase.dart';
import '../models/session.dart';
import '../models/milestone.dart';
import '../models/summary.dart';
import 'api_client.dart';

class TrackService {
  final ApiClient _client;
  TrackService(this._client);

  Future<List<Track>> getTracks({bool includeArchived = false}) async {
    final res = await _client.dio.get(
      '/tracks',
      queryParameters: includeArchived ? {'includeArchived': 'true'} : null,
    );
    return (res.data as List).map((e) => Track.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Track> createTrack(Map<String, dynamic> body) async {
    final res = await _client.dio.post('/tracks', data: body);
    return Track.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Track> updateTrack(String id, Map<String, dynamic> body) async {
    final res = await _client.dio.patch('/tracks/$id', data: body);
    return Track.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deleteTrack(String id) async {
    await _client.dio.delete('/tracks/$id');
  }

  Future<List<TrackSummary>> getSummary() async {
    final res = await _client.dio.get('/summary');
    return (res.data as List).map((e) => TrackSummary.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Session>> getSessions({String? trackId}) async {
    final res = await _client.dio.get(
      '/sessions',
      queryParameters: trackId != null ? {'trackId': trackId} : null,
    );
    return (res.data as List).map((e) => Session.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Session> createSession(String trackId, int minutes, String date, {String? notes}) async {
    final res = await _client.dio.post('/sessions', data: {
      'trackId': trackId,
      'minutes': minutes,
      'date': date,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    return Session.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deleteSession(String id) async {
    await _client.dio.delete('/sessions/$id');
  }

  Future<List<Milestone>> getMilestones({String? trackId}) async {
    final res = await _client.dio.get(
      '/milestones',
      queryParameters: trackId != null ? {'trackId': trackId} : null,
    );
    return (res.data as List).map((e) => Milestone.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Milestone> createMilestone(Map<String, dynamic> body) async {
    final res = await _client.dio.post('/milestones', data: body);
    return Milestone.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deleteMilestone(String id) async {
    await _client.dio.delete('/milestones/$id');
  }

  Future<List<Phase>> getPhases() async {
    final res = await _client.dio.get('/phases');
    return (res.data as List).map((e) => Phase.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Phase> createPhase(Map<String, dynamic> body) async {
    final res = await _client.dio.post('/phases', data: body);
    return Phase.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Phase> updatePhase(String id, Map<String, dynamic> body) async {
    final res = await _client.dio.patch('/phases/$id', data: body);
    return Phase.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deletePhase(String id) async {
    await _client.dio.delete('/phases/$id');
  }
}
