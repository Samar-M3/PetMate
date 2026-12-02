import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_theme.dart';
import '../../models/vet_model.dart';
import '../../providers/care_events_provider.dart';
import '../../utils/care_format.dart';
import '../../widgets/care_ui.dart';
import 'book_appointment_screen.dart';

class VetListScreen extends ConsumerStatefulWidget {
  const VetListScreen({super.key});

  @override
  ConsumerState<VetListScreen> createState() => _VetListScreenState();
}

class _VetListScreenState extends ConsumerState<VetListScreen> {
  String _searchQuery = '';

  bool _matches(Vet v) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    return v.name.toLowerCase().contains(q) ||
        v.specialty.toLowerCase().contains(q) ||
        v.clinicName.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final vetsAsync = ref.watch(veterinariansProvider);

    return Scaffold(
      backgroundColor: CareTheme.background,
      appBar: careAppBar('Book a Vet Clinic'),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Search field with improved styling
            Container(
              decoration: BoxDecoration(
                color: CareTheme.cardBg,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Search doctor, clinic or specialty...',
                  hintStyle: const TextStyle(color: CareTheme.mutedText, fontSize: 15),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: CareTheme.mutedText,
                    size: 22,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: vetsAsync.when(
                loading: () => const CareLoading(),
                error: (err, _) => CareErrorRetry(
                  error: err,
                  onRetry: () => ref.invalidate(veterinariansProvider),
                ),
                data: (vets) {
                  final filtered = vets
                      .where(
                        (v) =>
                            v.isVerified &&
                            v.isAcceptingBookings &&
                            _matches(v),
                      )
                      .toList();

                  return RefreshIndicator(
                    onRefresh: () =>
                        ref.read(careVetsProvider.notifier).refresh(),
                    child: filtered.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 120),
                              _EmptyState(),
                            ],
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 16),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) =>
                                _buildVetCard(filtered[index]),
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVetCard(Vet vet) {
    final hasSlots = vet.availableSlots.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: CareTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: hasSlots
              ? () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookAppointmentScreen(vet: vet),
                    ),
                  )
              : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Vet avatar, info, rating & fee
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Vet avatar with clinic icon
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: CareTheme.sageGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: CareTheme.sageGreen.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Icon(
                              Icons.medical_services_rounded,
                              size: 28,
                              color: CareTheme.sageGreen,
                            ),
                          ),
                          // Verified badge
                          if (vet.isVerified)
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: CareTheme.deepOlive,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: CareTheme.cardBg,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.verified_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Vet info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  vet.name,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: CareTheme.charcoal,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              // Verified label
                              if (vet.isVerified) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: CareTheme.deepOlive.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text(
                                    'Verified',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: CareTheme.deepOlive,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          // Specialty with icon
                          Row(
                            children: [
                              Icon(
                                Icons.local_hospital_rounded,
                                size: 14,
                                color: CareTheme.mutedText,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  vet.specialty,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: CareTheme.mutedText,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          // Clinic name & address
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_rounded,
                                size: 14,
                                color: CareTheme.deepOlive,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  vet.address.isEmpty
                                      ? vet.clinicName
                                      : '${vet.clinicName} • ${vet.address}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: CareTheme.deepOlive,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Rating & fee column
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Rating with stars
                        if (vet.rating > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 16,
                                color: Colors.amber,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                vet.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: CareTheme.charcoal,
                                ),
                              ),
                            ],
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: CareTheme.sageGreen.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'New',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: CareTheme.sageGreen,
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        // Consultation fee
                        if (vet.fee > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: CareTheme.terracotta.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              formatFee(vet.fee),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: CareTheme.terracotta,
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: CareTheme.mutedText.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Fee: At Clinic',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: CareTheme.mutedText,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Divider
                Divider(
                  color: CareTheme.mutedText.withValues(alpha: 0.15),
                  height: 1,
                ),
                const SizedBox(height: 16),
                // Bottom row: Available slots indicator & book button
                Row(
                  children: [
                    // Slots indicator
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: hasSlots
                                  ? CareTheme.sageGreen.withValues(alpha: 0.1)
                                  : Colors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              hasSlots
                                  ? Icons.access_time_rounded
                                  : Icons.block_rounded,
                              size: 16,
                              color: hasSlots
                                  ? CareTheme.sageGreen
                                  : Colors.orange.shade700,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasSlots
                                      ? '${vet.availableSlots.length} slots available'
                                      : 'No slots available',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: hasSlots
                                        ? CareTheme.sageGreen
                                        : Colors.orange.shade700,
                                  ),
                                ),
                                if (hasSlots && vet.availableSlots.isNotEmpty)
                                  Text(
                                    'Earliest: ${vet.availableSlots.first}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: CareTheme.mutedText,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Book button
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CareTheme.terracotta,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      onPressed: hasSlots
                          ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      BookAppointmentScreen(vet: vet),
                                ),
                              )
                          : null,
                      child: Text(
                        hasSlots ? 'Book Appointment' : 'Unavailable',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: CareTheme.sageGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_hospital_rounded,
                size: 48,
                color: CareTheme.sageGreen,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No Vets Available',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: CareTheme.charcoal,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'No veterinarians are currently accepting\nnew appointments. Please check back later.',
              style: const TextStyle(
                fontSize: 14,
                color: CareTheme.mutedText,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Go Back'),
              style: OutlinedButton.styleFrom(
                foregroundColor: CareTheme.terracotta,
                side: const BorderSide(color: CareTheme.terracotta, width: 1.5),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
