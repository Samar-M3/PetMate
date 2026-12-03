import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/meetup_repository.dart';
import '../../domain/entities/meetup_entities.dart';

class MeetupsNotifier extends AsyncNotifier<List<MeetupModel>> {
  @override
  Future<List<MeetupModel>> build() async {
    final repo = ref.watch(meetupRepositoryProvider);
    return repo.getMeetups();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(meetupRepositoryProvider).getMeetups(),
    );
  }

  void upsertMeetup(MeetupModel updated) {
    final current = state.value ?? const <MeetupModel>[];
    final idx = current.indexWhere((m) => m.id == updated.id);
    final next = List<MeetupModel>.from(current);
    if (idx >= 0) {
      next[idx] = updated;
    } else {
      next.insert(0, updated);
    }
    next.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    state = AsyncValue.data(next);
  }

  Future<MeetupModel> createMeetup({
    required String matchId,
    required MeetupType type,
    required DateTime scheduledAt,
    required String location,
    String? locationDetails,
    String? notes,
  }) async {
    final created = await ref
        .read(meetupRepositoryProvider)
        .createMeetup(
          matchId: matchId,
          type: type,
          scheduledAt: scheduledAt,
          location: location,
          locationDetails: locationDetails,
          notes: notes,
        );
    upsertMeetup(created);
    return created;
  }

  Future<MeetupModel> respondToMeetup(
    String meetupId, {
    required String action,
  }) async {
    final updated = await ref
        .read(meetupRepositoryProvider)
        .respondToMeetup(meetupId, action: action);
    upsertMeetup(updated);
    ref.invalidate(meetupByIdProvider(meetupId));
    return updated;
  }

  Future<MeetupModel> proposeReschedule(
    String meetupId, {
    required DateTime scheduledAt,
    String? location,
    String? locationDetails,
    String? reason,
  }) async {
    final updated = await ref
        .read(meetupRepositoryProvider)
        .proposeReschedule(
          meetupId,
          scheduledAt: scheduledAt,
          location: location,
          locationDetails: locationDetails,
          reason: reason,
        );
    upsertMeetup(updated);
    ref.invalidate(meetupByIdProvider(meetupId));
    return updated;
  }

  Future<MeetupModel> respondToReschedule(
    String meetupId, {
    required String action,
    String? proposalId,
  }) async {
    final updated = await ref
        .read(meetupRepositoryProvider)
        .respondToReschedule(
          meetupId,
          action: action,
          proposalId: proposalId,
        );
    upsertMeetup(updated);
    ref.invalidate(meetupByIdProvider(meetupId));
    return updated;
  }

  Future<MeetupModel> cancelMeetup(String meetupId, {String? reason}) async {
    final updated = await ref
        .read(meetupRepositoryProvider)
        .cancelMeetup(meetupId, reason: reason);
    upsertMeetup(updated);
    ref.invalidate(meetupByIdProvider(meetupId));
    return updated;
  }

  Future<MeetupModel> reportAttendance(
    String meetupId, {
    required String status,
  }) async {
    final updated = await ref
        .read(meetupRepositoryProvider)
        .reportAttendance(meetupId, status: status);
    upsertMeetup(updated);
    ref.invalidate(meetupByIdProvider(meetupId));
    return updated;
  }
}

final meetupsProvider =
    AsyncNotifierProvider<MeetupsNotifier, List<MeetupModel>>(
      MeetupsNotifier.new,
    );

final meetupByIdProvider = FutureProvider.autoDispose
    .family<MeetupModel, String>((ref, meetupId) async {
      final repo = ref.watch(meetupRepositoryProvider);
      return repo.getMeetupById(meetupId);
    });

final pendingMeetupsCountProvider = Provider<int>((ref) {
  final meetupsAsync = ref.watch(meetupsProvider);
  final list = meetupsAsync.value ?? const <MeetupModel>[];
  return list.where((m) => m.needsMyResponse).length;
});
