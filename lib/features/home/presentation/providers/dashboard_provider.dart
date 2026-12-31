import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';

/// Dashboard State Models

class DashboardStats {
  final int matches;
  final int messages;
  final int playdates;
  final TrendDirection? matchesTrend;
  final TrendDirection? messagesTrend;
  final TrendDirection? playdatesTrend;

  const DashboardStats({
    required this.matches,
    required this.messages,
    required this.playdates,
    this.matchesTrend,
    this.messagesTrend,
    this.playdatesTrend,
  });

  factory DashboardStats.empty() => const DashboardStats(
        matches: 0,
        messages: 0,
        playdates: 0,
      );

  DashboardStats copyWith({
    int? matches,
    int? messages,
    int? playdates,
    TrendDirection? matchesTrend,
    TrendDirection? messagesTrend,
    TrendDirection? playdatesTrend,
  }) {
    return DashboardStats(
      matches: matches ?? this.matches,
      messages: messages ?? this.messages,
      playdates: playdates ?? this.playdates,
      matchesTrend: matchesTrend ?? this.matchesTrend,
      messagesTrend: messagesTrend ?? this.messagesTrend,
      playdatesTrend: playdatesTrend ?? this.playdatesTrend,
    );
  }
}

enum TrendDirection { up, down, neutral }

class ActivityItem {
  final String id;
  final ActivityType type;
  final String title;
  final String subtitle;
  final String timeAgo;
  final DateTime timestamp;

  const ActivityItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.timeAgo,
    required this.timestamp,
  });
}

enum ActivityType { match, message, playdate }

class UpcomingCareItem {
  final String id;
  final String petId;
  final String petName;
  final String petImageUrl;
  final CareType type;
  final String title;
  final String description;
  final DateTime scheduledDate;
  final String? location;
  final String? vetName;

  const UpcomingCareItem({
    required this.id,
    required this.petId,
    required this.petName,
    required this.petImageUrl,
    required this.type,
    required this.title,
    required this.description,
    required this.scheduledDate,
    this.location,
    this.vetName,
  });

  String get timeAgo {
    final now = DateTime.now();
    final diff = scheduledDate.difference(now);
    if (diff.inDays > 0) return '${diff.inDays}d left';
    if (diff.inHours > 0) return '${diff.inHours}h left';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m left';
    return 'Today';
  }
}

enum CareType { vaccination, checkup, grooming, medication, other }

/// Dashboard State
class DashboardState {
  final bool isLoading;
  final String? error;
  final DashboardStats? stats;
  final List<ActivityItem> recentActivity;
  final List<UpcomingCareItem> upcomingCare;

  const DashboardState({
    this.isLoading = false,
    this.error,
    this.stats,
    this.recentActivity = const [],
    this.upcomingCare = const [],
  });

  DashboardState copyWith({
    bool? isLoading,
    String? error,
    DashboardStats? stats,
    List<ActivityItem>? recentActivity,
    List<UpcomingCareItem>? upcomingCare,
    bool clearError = false,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      stats: stats ?? this.stats,
      recentActivity: recentActivity ?? this.recentActivity,
      upcomingCare: upcomingCare ?? this.upcomingCare,
    );
  }
}

/// Dashboard Notifier
class DashboardNotifier extends Notifier<DashboardState> {
  @override
  DashboardState build() {
    return const DashboardState(isLoading: true);
  }

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // Simulate API calls - replace with actual repository calls
      await Future.delayed(const Duration(milliseconds: 800));

      final stats = await _fetchStats();
      final activity = await _fetchRecentActivity();
      final care = await _fetchUpcomingCare();

      state = state.copyWith(
        isLoading: false,
        stats: stats,
        recentActivity: activity,
        upcomingCare: care,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _formatError(e),
      );
    }
  }

  Future<DashboardStats> _fetchStats() async {
    // TODO: Replace with actual API call
    // final result = await ref.read(dashboardRepositoryProvider).getStats();
    await Future.delayed(const Duration(milliseconds: 300));
    return DashboardStats(
      matches: 12,
      messages: 5,
      playdates: 3,
      matchesTrend: TrendDirection.up,
      messagesTrend: TrendDirection.neutral,
      playdatesTrend: TrendDirection.up,
    );
  }

  Future<List<ActivityItem>> _fetchRecentActivity() async {
    // TODO: Replace with actual API call
    await Future.delayed(const Duration(milliseconds: 400));
    return [
      ActivityItem(
        id: 'act_1',
        type: ActivityType.match,
        title: 'New Match!',
        subtitle: 'You and Buddy liked each other',
        timeAgo: '2h ago',
        timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      ActivityItem(
        id: 'act_2',
        type: ActivityType.message,
        title: 'New Message',
        subtitle: 'Sarah: "Buddy would love to meet!"',
        timeAgo: '5h ago',
        timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      ),
      ActivityItem(
        id: 'act_3',
        type: ActivityType.playdate,
        title: 'Playdate Confirmed',
        subtitle: 'Saturday 10 AM at Central Park',
        timeAgo: '1d ago',
        timestamp: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ];
  }

  Future<List<UpcomingCareItem>> _fetchUpcomingCare() async {
    // TODO: Replace with actual API call
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      UpcomingCareItem(
        id: 'care_1',
        petId: 'pet_1',
        petName: 'Buddy',
        petImageUrl: 'https://images.unsplash.com/photo-1552053831-71594a27632d?w=400',
        type: CareType.vaccination,
        title: 'DHPP Booster Vaccination',
        description: 'Annual booster shot due',
        scheduledDate: DateTime.now().add(const Duration(days: 3)),
        location: 'Pawsome Vet Clinic',
        vetName: 'Dr. Sarah Mitchell',
      ),
      UpcomingCareItem(
        id: 'care_2',
        petId: 'pet_2',
        petName: 'Luna',
        petImageUrl: 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=400',
        type: CareType.checkup,
        title: 'Annual Wellness Exam',
        description: 'Routine checkup and dental cleaning',
        scheduledDate: DateTime.now().add(const Duration(days: 10)),
        location: 'Happy Paws Veterinary',
        vetName: 'Dr. James Chen',
      ),
    ];
  }

  void setActivePet(String petId) {
    // Trigger reload with new active pet context
    loadDashboard();
  }

  String _formatError(Object error) {
    if (error is NetworkException) {
      return 'Please check your internet connection and try again.';
    }
    if (error is AppException && error.message.isNotEmpty) {
      return error.message;
    }
    return 'Unable to load dashboard. Please try again.';
  }
}

final dashboardProvider = NotifierProvider<DashboardNotifier, DashboardState>(
  DashboardNotifier.new,
);