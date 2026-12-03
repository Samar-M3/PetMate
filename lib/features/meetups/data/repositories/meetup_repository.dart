import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_client.dart';
import '../../domain/entities/meetup_entities.dart';

final meetupRepositoryProvider = Provider<MeetupRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return MeetupRepository(apiClient);
});

class MeetupRepository {
  final ApiClient _apiClient;

  MeetupRepository(this._apiClient);

  Future<MeetupModel> createMeetup({
    required String matchId,
    required MeetupType type,
    required DateTime scheduledAt,
    required String location,
    String? locationDetails,
    String? notes,
  }) async {
    final response = await _apiClient.post(
      '/meetups',
      body: {
        'matchId': matchId,
        'type': type.apiValue,
        'scheduledAt': scheduledAt.toUtc().toIso8601String(),
        'location': location.trim(),
        if (locationDetails != null && locationDetails.trim().isNotEmpty)
          'locationDetails': locationDetails.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );

    if (response is Map<String, dynamic> &&
        response['meetup'] is Map<String, dynamic>) {
      return MeetupModel.fromJson(response['meetup'] as Map<String, dynamic>);
    }
    throw Exception('Failed to create meetup');
  }

  Future<List<MeetupModel>> getMeetups() async {
    final response = await _apiClient.get('/meetups');
    if (response is Map<String, dynamic> && response['meetups'] is List) {
      return (response['meetups'] as List)
          .whereType<Map<String, dynamic>>()
          .map(MeetupModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<MeetupModel> getMeetupById(String meetupId) async {
    final response = await _apiClient.get('/meetups/$meetupId');
    if (response is Map<String, dynamic> &&
        response['meetup'] is Map<String, dynamic>) {
      return MeetupModel.fromJson(response['meetup'] as Map<String, dynamic>);
    }
    throw Exception('Failed to load meetup details');
  }

  Future<MeetupModel> respondToMeetup(
    String meetupId, {
    required String action, // 'ACCEPT' | 'DECLINE'
  }) async {
    final response = await _apiClient.patch(
      '/meetups/$meetupId/respond',
      body: {'action': action},
    );
    if (response is Map<String, dynamic> &&
        response['meetup'] is Map<String, dynamic>) {
      return MeetupModel.fromJson(response['meetup'] as Map<String, dynamic>);
    }
    throw Exception('Failed to respond to meetup');
  }

  Future<MeetupModel> proposeReschedule(
    String meetupId, {
    required DateTime scheduledAt,
    String? location,
    String? locationDetails,
    String? reason,
  }) async {
    final response = await _apiClient.post(
      '/meetups/$meetupId/reschedule',
      body: {
        'scheduledAt': scheduledAt.toUtc().toIso8601String(),
        if (location != null && location.trim().isNotEmpty)
          'location': location.trim(),
        if (locationDetails != null)
          'locationDetails': locationDetails.trim(),
        if (reason != null && reason.trim().isNotEmpty)
          'reason': reason.trim(),
      },
    );
    if (response is Map<String, dynamic> &&
        response['meetup'] is Map<String, dynamic>) {
      return MeetupModel.fromJson(response['meetup'] as Map<String, dynamic>);
    }
    throw Exception('Failed to propose reschedule');
  }

  Future<MeetupModel> respondToReschedule(
    String meetupId, {
    required String action, // 'ACCEPT' | 'DECLINE'
    String? proposalId,
  }) async {
    final response = await _apiClient.patch(
      '/meetups/$meetupId/reschedule/respond',
      body: {
        'action': action,
        if (proposalId != null && proposalId.isNotEmpty)
          'proposalId': proposalId,
      },
    );
    if (response is Map<String, dynamic> &&
        response['meetup'] is Map<String, dynamic>) {
      return MeetupModel.fromJson(response['meetup'] as Map<String, dynamic>);
    }
    throw Exception('Failed to respond to reschedule proposal');
  }

  Future<MeetupModel> cancelMeetup(String meetupId, {String? reason}) async {
    final response = await _apiClient.patch(
      '/meetups/$meetupId/cancel',
      body: {
        if (reason != null && reason.trim().isNotEmpty)
          'reason': reason.trim(),
      },
    );
    if (response is Map<String, dynamic> &&
        response['meetup'] is Map<String, dynamic>) {
      return MeetupModel.fromJson(response['meetup'] as Map<String, dynamic>);
    }
    throw Exception('Failed to cancel meetup');
  }

  Future<MeetupModel> reportAttendance(
    String meetupId, {
    required String status, // 'ATTENDED' | 'NO_SHOW'
  }) async {
    final response = await _apiClient.patch(
      '/meetups/$meetupId/attendance',
      body: {'status': status},
    );
    if (response is Map<String, dynamic> &&
        response['meetup'] is Map<String, dynamic>) {
      return MeetupModel.fromJson(response['meetup'] as Map<String, dynamic>);
    }
    throw Exception('Failed to report attendance');
  }
}
