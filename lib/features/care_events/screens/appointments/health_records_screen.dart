import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../models/app_theme.dart';
import '../../models/appointment_model.dart';
import '../../providers/care_events_provider.dart';
import '../../utils/care_format.dart';
import '../../widgets/care_ui.dart';

class HealthRecordsScreen extends ConsumerWidget {
  const HealthRecordsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userPets = ref.watch(authStateProvider).user?.pets ?? [];

    // State for selected pet filter
    final selectedPetName = ref.watch(selectedPetNameProvider);

    // Filter appointments by selected pet (if any)
    final filteredApptsAsync = ref.watch(_filteredAppointmentsProvider(selectedPetName));
    final nextVaccine = ref.watch(_nextVaccineDueProvider(selectedPetName));

    return Scaffold(
      backgroundColor: CareTheme.background,
      appBar: careAppBar('Pet Health Records'),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pet selector dropdown (if user has multiple pets)
            if (userPets.length > 1) ...[
              _PetSelector(
                pets: userPets,
                selectedPetName: selectedPetName,
                onChanged: (petName) =>
                    ref.read(selectedPetNameProvider.notifier).setPetName(petName),
              ),
              const SizedBox(height: 16),
            ] else if (userPets.isNotEmpty) ...[
              // Show single pet indicator
              _SinglePetIndicator(pet: userPets.first),
              const SizedBox(height: 16),
            ],
            // Upcoming vaccination card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: CareTheme.deepOlive,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.vaccines_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Upcoming Vaccination',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          nextVaccine == null
                              ? 'No vaccinations due. Your vet will add dates after a visit.'
                              : 'Next vaccine due ${formatCareDate(nextVaccine)}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Past Clinic Notes',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: CareTheme.charcoal,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: filteredApptsAsync.when(
                loading: () => const CareLoading(),
                error: (e, _) => CareErrorRetry(
                  error: e,
                  onRetry: () => ref.invalidate(appointmentsProvider),
                ),
                data: (completed) {
                  if (completed.isEmpty) {
                    return CareMessage(
                      userPets.isEmpty
                          ? 'Add a pet to start tracking health records.'
                          : 'No completed clinic records for ${selectedPetName ?? userPets.first.name} yet.',
                    );
                  }
                  return ListView.builder(
                    itemCount: completed.length,
                    itemBuilder: (context, index) =>
                        _recordCard(completed[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recordCard(Appointment rec) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CareTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${rec.petName} • ${rec.reason} (${rec.date})',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: CareTheme.charcoal,
            ),
          ),
          Text(
            'Vet: ${rec.vetName}',
            style: const TextStyle(fontSize: 12, color: CareTheme.mutedText),
          ),
          const SizedBox(height: 8),
          Text(
            rec.vetNotes ?? 'No notes added.',
            style: const TextStyle(color: CareTheme.charcoal),
          ),
        ],
      ),
    );
  }
}

class _PetSelector extends StatelessWidget {
  final List<dynamic> pets;
  final String? selectedPetName;
  final ValueChanged<String?> onChanged;

  const _PetSelector({
    required this.pets,
    required this.selectedPetName,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CareTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CareTheme.sageGreen.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Select Pet',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: CareTheme.charcoal,
            ),
          ),
          const SizedBox(height: 10),
          // Custom dropdown button to avoid FormField overflow issues
          Container(
            decoration: BoxDecoration(
              color: CareTheme.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CareTheme.mutedText.withValues(alpha: 0.3)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: selectedPetName,
                hint: Text(
                  'Choose a pet to view records',
                  style: TextStyle(
                    fontSize: 14,
                    color: CareTheme.mutedText,
                  ),
                ),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: CareTheme.mutedText,
                ),
                iconSize: 24,
                elevation: 2,
                dropdownColor: CareTheme.cardBg,
                style: TextStyle(
                  fontSize: 14,
                  color: CareTheme.charcoal,
                ),
                underline: const SizedBox(),
                borderRadius: BorderRadius.circular(12),
                menuMaxHeight: 300,
                items: [
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text('All Pets'),
                  ),
                  ...pets.map((pet) => DropdownMenuItem<String>(
                        value: pet.name,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: CareTheme.sageGreen,
                              backgroundImage: pet.imageUrl != null &&
                                      pet.imageUrl!.isNotEmpty
                                  ? NetworkImage(pet.imageUrl!)
                                  : null,
                              child: pet.imageUrl == null || pet.imageUrl!.isEmpty
                                  ? const Icon(Icons.pets, size: 16, color: Colors.white)
                                  : null,
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                pet.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SinglePetIndicator extends StatelessWidget {
  final dynamic pet;

  const _SinglePetIndicator({required this.pet});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CareTheme.sageGreen.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CareTheme.sageGreen.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: CareTheme.sageGreen,
            backgroundImage: pet.imageUrl != null && pet.imageUrl!.isNotEmpty
                ? NetworkImage(pet.imageUrl!)
                : null,
            child: pet.imageUrl == null || pet.imageUrl!.isEmpty
                ? const Icon(Icons.pets, size: 20, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Viewing records for',
                  style: TextStyle(
                    fontSize: 12,
                    color: CareTheme.mutedText,
                  ),
                ),
                Text(
                  pet.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: CareTheme.charcoal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Notifier for selected pet name filter (null = all pets)
class SelectedPetNameNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setPetName(String? petName) => state = petName;
}

/// Provider for selected pet name filter (null = all pets)
final selectedPetNameProvider =
    NotifierProvider<SelectedPetNameNotifier, String?>(SelectedPetNameNotifier.new);

/// Filtered appointments provider - filters completed appointments by pet name
final _filteredAppointmentsProvider = Provider.family<AsyncValue<List<Appointment>>, String?>((
  ref,
  petName,
) {
  final apptsAsync = ref.watch(appointmentsProvider);
  return apptsAsync.whenData((list) {
    var completed = list.where((a) => a.status == Appointment.completed).toList();
    if (petName != null) {
      completed = completed.where((a) => a.petName == petName).toList();
    }
    return completed;
  });
});

/// Next vaccine due provider filtered by pet name
final _nextVaccineDueProvider = Provider.family<DateTime?, String?>(
  (ref, petName) {
    final apptsAsync = ref.watch(appointmentsProvider);
    final appts = apptsAsync.maybeWhen(data: (list) => list, orElse: () => const <Appointment>[]);
    final today = todayDate();
    DateTime? best;
    for (final a in appts) {
      if (petName != null && a.petName != petName) continue;
      final d = parseCareDate(a.nextVaccineDue);
      if (d == null || d.isBefore(today)) continue;
      if (best == null || d.isBefore(best)) best = d;
    }
    return best;
  },
);
