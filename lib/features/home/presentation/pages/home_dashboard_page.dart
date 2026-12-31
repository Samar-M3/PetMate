import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/dashboard_pet_card.dart';
import '../widgets/dashboard_stat_card.dart';
import '../widgets/dashboard_section_header.dart';
import '../widgets/quick_action_button.dart';
import '../widgets/upcoming_care_card.dart';

/// Home Dashboard Screen
/// 
/// Follows PetMate Design System (MASTER.md):
/// - Claymorphism style: soft shadows, rounded corners (16-24px), tactile surfaces
/// - Warm color palette: Primary #F97316, Accent #2563EB, Background #FFF7ED
/// - Typography: Varela Round (headings) + Nunito Sans (body)
/// - Real icons (Material Icons), realistic pet data
/// - Loading, empty, and error states
/// - Clean cards, legible typography, clear visual hierarchy
class HomeDashboardPage extends ConsumerStatefulWidget {
  const HomeDashboardPage({super.key});

  @override
  ConsumerState<HomeDashboardPage> createState() => _HomeDashboardPageState();
}

class _HomeDashboardPageState extends ConsumerState<HomeDashboardPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dashboardProvider.notifier).loadDashboard();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final user = authState.user;
    final dashboardState = ref.watch(dashboardProvider);
    final dashboardNotifier = ref.read(dashboardProvider.notifier);

    // Handle auth state
    if (user == null) {
      return _buildUnauthenticatedView();
    }

    final userPets = user.pets.where((p) => p.isActive).toList();
    final activePet = userPets.isNotEmpty ? userPets.first : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Header with pull-to-refresh
            SliverAppBar(
              expandedHeight: 120,
              floating: false,
              pinned: false,
              snap: false,
              backgroundColor: AppColors.background,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
                expandedTitleScale: 1.0,
                background: _buildHeader(user, activePet, dashboardState),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.notifications_none_rounded, size: 26),
                  color: AppColors.textPrimary,
                  onPressed: () => context.push('/notifications'),
                  tooltip: 'Notifications',
                ),
                IconButton(
                  icon: const Icon(Icons.settings_rounded, size: 26),
                  color: AppColors.textPrimary,
                  onPressed: () => context.push('/settings'),
                  tooltip: 'Settings',
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
            ),

            // Main Content
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xl),
                child: _buildContent(userPets, activePet, dashboardState, dashboardNotifier),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(UserEntity user, PetEntity? activePet, DashboardState state) {
    final profile = user.profile;
    final petName = activePet?.name ?? 'your pets';
    final greeting = _getGreeting();
    final avatarUrl = activePet?.effectiveImageUrl ?? profile?.effectiveImageUrl;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.background,
            AppColors.surfaceVariant,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar
            Hero(
              tag: 'dashboard-avatar-${activePet?.id ?? user.id}',
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadowColor.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: avatarUrl != null && avatarUrl.startsWith('http')
                      ? AppNetworkImage(
                          imageUrl: avatarUrl,
                          fit: BoxFit.cover,
                          backgroundColor: AppColors.surfaceVariant,
                        )
                      : Container(
                          color: AppColors.primaryContainer,
                          child: Center(
                            child: Text(
                              petName.isNotEmpty ? petName[0].toUpperCase() : 'P',
                              style: AppTypography.headingSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            // Greeting & Pet Name
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    greeting,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'How\'s $petName today?',
                    style: AppTypography.headingMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // Quick status indicator
            if (activePet != null) _buildPetStatusBadge(activePet),
          ],
        ),
      ),
    );
  }

  Widget _buildPetStatusBadge(PetEntity pet) {
    String status;
    Color bgColor;
    Color textColor;
    IconData icon;

    if (pet.vaccinationStatus?.toLowerCase() == 'up to date') {
      status = 'Vaccinated';
      bgColor = AppColors.successContainer;
      textColor = AppColors.success;
      icon = Icons.verified_rounded;
    } else if (pet.vaccinationStatus?.toLowerCase() == 'due soon') {
      status = 'Vaccine Due';
      bgColor = AppColors.warningContainer;
      textColor = AppColors.warning;
      icon = Icons.schedule_rounded;
    } else {
      status = 'Check Health';
      bgColor = AppColors.infoContainer;
      textColor = AppColors.info;
      icon = Icons.health_and_safety_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        border: Border.all(color: textColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            status,
            style: AppTypography.labelSmall.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _buildContent(
    List<PetEntity> userPets,
    PetEntity? activePet,
    DashboardState state,
    DashboardNotifier notifier,
  ) {
    // Loading state
    if (state.isLoading && state.stats == null) {
      return _buildLoadingSkeleton();
    }

    // Error state
    if (state.error != null && state.stats == null) {
      return _buildErrorState(state.error!, notifier);
    }

    // Content
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Quick Stats Row
        DashboardSectionHeader(
          title: 'Overview',
          actionLabel: 'View All',
          onActionTap: () => context.push('/stats'),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildStatsRow(state.stats),
        const SizedBox(height: AppSpacing.xl),

        // Your Pets Section
        if (userPets.isNotEmpty) ...[
          DashboardSectionHeader(
            title: 'Your Pets',
            actionLabel: 'Manage',
            onActionTap: () => context.push('/my-pets'),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildPetsCarousel(userPets, activePet),
          const SizedBox(height: AppSpacing.xl),
        ] else ...[
          _buildEmptyPetsState(),
          const SizedBox(height: AppSpacing.xl),
        ],

        // Recent Matches / Activity
        DashboardSectionHeader(
          title: 'Recent Activity',
          actionLabel: 'View All',
          onActionTap: () => context.push('/activity'),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildRecentActivity(state.recentActivity),
        const SizedBox(height: AppSpacing.xl),

        // Upcoming Care Events
        DashboardSectionHeader(
          title: 'Upcoming Care',
          actionLabel: 'Schedule',
          onActionTap: () => context.push('/care-events'),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildUpcomingCare(state.upcomingCare),
        const SizedBox(height: AppSpacing.xl),

        // Quick Actions
        DashboardSectionHeader(
          title: 'Quick Actions',
        ),
        const SizedBox(height: AppSpacing.md),
        _buildQuickActions(),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildStatsRow(DashboardStats? stats) {
    final data = stats ?? DashboardStats.empty();

    return Row(
      children: [
        Expanded(
          child: DashboardStatCard(
            label: 'Matches',
            value: data.matches.toString(),
            icon: Icons.favorite_rounded,
            color: AppColors.primary,
            trend: data.matchesTrend,
            onTap: () => context.push('/matches'),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: DashboardStatCard(
            label: 'Messages',
            value: data.messages.toString(),
            icon: Icons.chat_bubble_outline_rounded,
            iconColor: AppColors.accent,
            color: AppColors.accent,
            trend: data.messagesTrend,
            onTap: () => context.push('/chats'),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: DashboardStatCard(
            label: 'Playdates',
            value: data.playdates.toString(),
            icon: Icons.calendar_today_rounded,
            iconColor: AppColors.success,
            color: AppColors.success,
            trend: data.playdatesTrend,
            onTap: () => context.push('/meetups'),
          ),
        ),
      ],
    );
  }

  Widget _buildPetsCarousel(List<PetEntity> pets, PetEntity? activePet) {
    return SizedBox(
      height: 180,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: pets.length + 1, // +1 for "Add Pet" card
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, index) {
          if (index == pets.length) {
            return _buildAddPetCard();
          }
          final pet = pets[index];
          final isActive = pet.id == activePet?.id;
          return DashboardPetCard(
            pet: pet,
            isActive: isActive,
            onTap: () => context.push('/pet/${pet.id}'),
            onActivate: () => ref.read(dashboardProvider.notifier).setActivePet(pet.id),
          );
        },
      ),
    );
  }

  Widget _buildAddPetCard() {
    return GestureDetector(
      onTap: () => context.push('/onboarding/pet'),
      child: Container(
        width: 150,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          border: Border.all(color: AppColors.border, width: 2, style: BorderStyle.solid),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowColor.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border, width: 2),
              ),
              child: const Icon(Icons.add_rounded, size: 28, color: AppColors.primary),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Add Pet',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Create profile',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPetsState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowColor.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.pets_rounded, size: 32, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'No Pets Yet',
            style: AppTypography.headingSmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Add your first pet to start discovering playdates and managing care',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              ),
              elevation: 0,
            ),
            onPressed: () => context.push('/onboarding/pet'),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(
              'Add Your Pet',
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.onPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity(List<ActivityItem> activity) {
    if (activity.isEmpty) {
      return _buildEmptyActivityState();
    }

    return Column(
      children: activity.take(3).map((item) => _buildActivityTile(item)).toList(),
    );
  }

  Widget _buildActivityTile(ActivityItem item) {
    final isMatch = item.type == ActivityType.match;
    final isMessage = item.type == ActivityType.message;

    Color bgColor;
    Color iconColor;
    IconData icon;

    if (isMatch) {
      bgColor = AppColors.primaryContainer;
      iconColor = AppColors.primary;
      icon = Icons.favorite_rounded;
    } else if (isMessage) {
      bgColor = AppColors.accentContainer;
      iconColor = AppColors.accent;
      icon = Icons.chat_bubble_outline_rounded;
    } else {
      bgColor = AppColors.successContainer;
      iconColor = AppColors.success;
      icon = Icons.calendar_today_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowColor.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            item.timeAgo,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyActivityState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.history_rounded, size: 24, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'No Recent Activity',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Start swiping to find matches and see activity here',
            textAlign: TextAlign.center,
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingCare(List<UpcomingCareItem> care) {
    if (care.isEmpty) {
      return _buildEmptyCareState();
    }

    return Column(
      children: care.take(2).map((item) => UpcomingCareCard(item: item)).toList(),
    );
  }

  Widget _buildEmptyCareState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.successContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.medical_services_rounded, size: 24, color: AppColors.success),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All Caught Up!',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'No upcoming care events. Schedule a vet visit or vaccination.',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => context.push('/care-events/add'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text('Schedule', style: AppTypography.labelMedium),
            style: TextButton.styleFrom(foregroundColor: AppColors.accent),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      QuickAction(
        label: 'Find Playdates',
        icon: Icons.search_rounded,
        color: AppColors.primary,
        onTap: () => context.push('/discover'),
      ),
      QuickAction(
        label: 'Schedule Vet',
        icon: Icons.medical_services_rounded,
        color: AppColors.accent,
        onTap: () => context.push('/care-events/add'),
      ),
      QuickAction(
        label: 'Shop Supplies',
        icon: Icons.shopping_bag_rounded,
        color: AppColors.success,
        onTap: () => context.push('/shop'),
      ),
      QuickAction(
        label: 'Meetups',
        icon: Icons.groups_rounded,
        color: AppColors.warning,
        onTap: () => context.push('/meetups'),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        childAspectRatio: 1.3,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) {
        return QuickActionButton(action: actions[index]);
      },
    );
  }

  Widget _buildLoadingSkeleton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSkeletonHeader(),
        const SizedBox(height: AppSpacing.xl),
        _buildSkeletonStatsRow(),
        const SizedBox(height: AppSpacing.xl),
        _buildSkeletonPetsCarousel(),
        const SizedBox(height: AppSpacing.xl),
        _buildSkeletonActivity(),
        const SizedBox(height: AppSpacing.xl),
        _buildSkeletonCare(),
        const SizedBox(height: AppSpacing.xl),
        _buildSkeletonQuickActions(),
      ],
    );
  }

  Widget _buildSkeletonHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
      child: Row(
        children: [
          _buildShimmerCircle(56),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildShimmerRect(width: 120, height: 16),
                const SizedBox(height: 8),
                _buildShimmerRect(width: 180, height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonStatsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: List.generate(3, (index) => Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index < 2 ? AppSpacing.md : 0),
            child: _buildShimmerCard(height: 100),
          ),
        )),
      ),
    );
  }

  Widget _buildSkeletonPetsCarousel() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: SizedBox(
        height: 180,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
          itemBuilder: (_, _) => _buildShimmerCard(width: 150, height: 180),
        ),
      ),
    );
  }

  Widget _buildSkeletonActivity() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        children: List.generate(3, (index) => Padding(
          padding: EdgeInsets.only(bottom: index < 2 ? AppSpacing.sm : 0),
          child: _buildShimmerCard(height: 72),
        )),
      ),
    );
  }

  Widget _buildSkeletonCare() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        children: List.generate(2, (index) => Padding(
          padding: EdgeInsets.only(bottom: index < 1 ? AppSpacing.sm : 0),
          child: _buildShimmerCard(height: 96),
        )),
      ),
    );
  }

  Widget _buildSkeletonQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          childAspectRatio: 1.3,
        ),
        itemCount: 4,
        itemBuilder: (_, _) => _buildShimmerCard(height: 96),
      ),
    );
  }

  Widget _buildShimmerCard({double? width, double? height}) {
    return ShimmerWidget(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.border),
        ),
      ),
    );
  }

  Widget _buildShimmerRect({required double width, required double height}) {
    return ShimmerWidget(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
      ),
    );
  }

  Widget _buildShimmerCircle(double size) {
    return ShimmerWidget(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _buildErrorState(String error, DashboardNotifier notifier) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.errorContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_rounded, size: 32, color: AppColors.error),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Unable to Load Dashboard',
              style: AppTypography.headingSmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              error,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                ),
                elevation: 0,
              ),
              onPressed: () => notifier.loadDashboard(),
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: Text(
                'Try Again',
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnauthenticatedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.pets_rounded, size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Welcome to PetMate',
              style: AppTypography.headingLarge.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Sign in to manage your pets, find playdates, and track care',
              style: AppTypography.bodyLarge.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                ),
                elevation: 0,
              ),
              onPressed: () => context.push('/login'),
              icon: const Icon(Icons.login_rounded, size: 20),
              label: Text(
                'Sign In',
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmer loading widget
class ShimmerWidget extends StatefulWidget {
  final Widget child;

  const ShimmerWidget({super.key, required this.child});

  @override
  State<ShimmerWidget> createState() => _ShimmerWidgetState();
}

class _ShimmerWidgetState extends State<ShimmerWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: [
                AppColors.surface,
                AppColors.surfaceVariant,
                AppColors.surface,
              ],
              stops: [
                _animation.value - 0.3,
                _animation.value,
                _animation.value + 0.3,
              ].map((v) => v.clamp(0.0, 1.0)).toList(),
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ).createShader(bounds);
          },
          blendMode: BlendMode.srcATop,
          child: widget.child,
        );
      },
    );
  }
}