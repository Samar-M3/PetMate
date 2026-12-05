import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../models/appointment_model.dart';
import '../models/vet_model.dart';
import '../providers/care_events_provider.dart';
import '../utils/care_format.dart';
import '../widgets/book_vet_hero_card.dart';
import '../widgets/quick_care_cards.dart';
import 'appointments/book_appointment_screen.dart';
import 'appointments/health_records_screen.dart';
import 'appointments/my_appointments_screen.dart';
import 'appointments/vet_list_screen.dart';
import 'vet_management/vet_admin_dashboard.dart';

class VetApptsHomeScreen extends ConsumerWidget {
  final String userRole;
  const VetApptsHomeScreen({super.key, this.userRole = 'PET_OWNER'});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apptsAsync = ref.watch(appointmentsProvider);
    final vetsAsync = ref.watch(veterinariansProvider);
    final nextVaccine = ref.watch(nextVaccineDueProvider);

    final upcomingList = apptsAsync.maybeWhen(
      data: (list) => list.where((a) => a.isUpcoming).toList(),
      orElse: () => const <Appointment>[],
    );
    final nextAppointment = upcomingList.isNotEmpty ? upcomingList.first : null;

    final listedVets = vetsAsync.maybeWhen(
      data: (vets) =>
          vets.where((v) => v.isVerified && v.isAcceptingBookings).toList(),
      orElse: () => const <Vet>[],
    );

    final fees = listedVets.where((v) => v.fee > 0).map((v) => v.fee);
    final startingFee = fees.isEmpty
        ? null
        : fees.reduce((a, b) => a < b ? a : b);
    final rated = listedVets.where((v) => v.rating > 0).toList();
    final avgRating = rated.isEmpty
        ? null
        : rated.map((v) => v.rating).reduce((a, b) => a + b) / rated.length;

    return RefreshIndicator(
      color: AppColors.primaryDark,
      onRefresh: () async {
        await Future.wait([
          ref.read(careVetsProvider.notifier).refresh(),
          ref.read(appointmentsProvider.notifier).refresh(),
        ]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Veterinary care',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'In-clinic visits and pet health records',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (userRole == 'VETERINARIAN' || userRole == 'ADMIN')
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.border),
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(
                      Icons.medical_services_outlined,
                      size: 16,
                      color: AppColors.primaryDark,
                    ),
                    label: const Text(
                      'Vet portal',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const VetAdminDashboard(),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            BookVetHeroCard(
              clinicCount: listedVets.isEmpty ? null : listedVets.length,
              startingFee: startingFee,
              rating: avgRating,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const VetListScreen()),
              ),
            ),
            if (nextAppointment != null) ...[
              const SizedBox(height: 12),
              _UpcomingVisitBanner(
                appointment: nextAppointment,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyAppointmentsScreen(),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            QuickCareCards(
              upcomingCount: upcomingList.length,
              nextVaccineDate: nextVaccine == null
                  ? null
                  : '${monthShort(nextVaccine)} ${nextVaccine.day}',
              onMyAppointmentsTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MyAppointmentsScreen()),
              ),
              onHealthRecordsTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HealthRecordsScreen()),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Available clinics',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const VetListScreen()),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.terracotta,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'See all',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            vetsAsync.when(
              loading: () => const _ClinicsLoadingState(),
              error: (_, _) => _ClinicsErrorState(
                onRetry: () => ref.invalidate(veterinariansProvider),
              ),
              data: (_) {
                if (listedVets.isEmpty) {
                  return const _ClinicsEmptyState();
                }
                final preview = listedVets.take(3).toList();
                return Column(
                  children: [
                    for (var i = 0; i < preview.length; i++) ...[
                      _ClinicPreviewCard(
                        vet: preview[i],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                BookAppointmentScreen(vet: preview[i]),
                          ),
                        ),
                      ),
                      if (i < preview.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingVisitBanner extends StatelessWidget {
  final Appointment appointment;
  final VoidCallback onTap;

  const _UpcomingVisitBanner({required this.appointment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.event_available_outlined,
                  size: 18,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Next visit • ${appointment.date}, ${appointment.timeSlot}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${appointment.petName} with ${appointment.vetName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClinicPreviewCard extends StatelessWidget {
  final Vet vet;
  final VoidCallback onTap;

  const _ClinicPreviewCard({required this.vet, required this.onTap});

  String _initials(String name) {
    final cleaned = name.replaceFirst(RegExp(r'^Dr\.?\s*', caseSensitive: false), '').trim();
    if (cleaned.isEmpty) return 'V';
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final slotCount = vet.availableSlots.length;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  _initials(vet.name),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vet.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${vet.specialty} • ${vet.clinicName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (vet.rating > 0) ...[
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            vet.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const Text(
                            '  •  ',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                        Text(
                          slotCount > 0
                              ? '$slotCount slot${slotCount == 1 ? '' : 's'} open'
                              : 'Check schedule',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: slotCount > 0
                                ? AppColors.success
                                : AppColors.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (vet.fee > 0)
                    Text(
                      formatFee(vet.fee),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  const SizedBox(height: 4),
                  const Text(
                    'Book',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.terracotta,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClinicsLoadingState extends StatelessWidget {
  const _ClinicsLoadingState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _ClinicsErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ClinicsErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Could not load clinics right now.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _ClinicsEmptyState extends StatelessWidget {
  const _ClinicsEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: const Text(
        'No verified clinics are accepting bookings right now.',
        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
    );
  }
}
