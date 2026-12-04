import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/in_app_notification_service.dart';
import '../providers/discovery_provider.dart';

class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  static const Color _deepTeal = Color(0xFF0F5C57);
  static const Color _softCoral = Color(0xFFE16F52);
  static const Color _darkText = Color(0xFF293A37);

  void _showBreedSearchSheet(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    final discoveryNotifier = ref.read(discoveryProvider.notifier);
    final currentBreedFilter = ref.read(discoveryProvider).breedFilter;
    
    if (currentBreedFilter != null) {
      controller.text = currentBreedFilter;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Search by Breed',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _darkText,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: _darkText),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter a breed name (e.g., Golden Retriever, Persian, Labrador)',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF6B7A75),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Breed name',
                  prefixIcon: const Icon(Icons.search_rounded, color: _deepTeal),
                  filled: true,
                  fillColor: const Color(0xFFF5F8F6),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  suffixIcon: currentBreedFilter != null
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, color: _darkText),
                          onPressed: () => controller.clear(),
                        )
                      : null,
                ),
                textInputAction: TextInputAction.search,
                onSubmitted: (value) {
                  final trimmed = value.trim();
                  discoveryNotifier.setBreedFilter(trimmed.isEmpty ? null : trimmed);
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        discoveryNotifier.setBreedFilter(null);
                        controller.clear();
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _darkText,
                        side: const BorderSide(color: Color(0xFFE0E8E2)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Clear Filter',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final trimmed = controller.text.trim();
                        discoveryNotifier.setBreedFilter(trimmed.isEmpty ? null : trimmed);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _softCoral,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Search',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
              if (currentBreedFilter != null) ...[
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'Currently filtering: "$currentBreedFilter"',
                    style: const TextStyle(
                      fontSize: 12,
                      color: _softCoral,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadNotifications = ref.watch(unreadNotificationsCountProvider);
    final breedFilter = ref.watch(discoveryProvider.select((s) => s.breedFilter));
    final hasBreedFilter = breedFilter != null && breedFilter.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Brand Logo & Wordmark
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: _deepTeal.withValues(alpha: 0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/icons/petmate-logo.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Text.rich(
                TextSpan(
                  text: 'Pet',
                  children: [
                    TextSpan(
                      text: 'Mate',
                      style: TextStyle(
                        color: _softCoral,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: _darkText,
                ),
              ),
            ],
          ),

          // Notification Bell, Search, & Location
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 0,
                child: InkWell(
                  onTap: () => context.push('/notifications'),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFE0E8E2),
                        width: 1.0,
                      ),
                    ),
                    child: Center(
                      child: Badge(
                        isLabelVisible: unreadNotifications > 0,
                        backgroundColor: _softCoral,
                        label: Text(
                          unreadNotifications > 99
                              ? '99+'
                              : '$unreadNotifications',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        child: Icon(
                          unreadNotifications > 0
                              ? Icons.notifications_rounded
                              : Icons.notifications_none_rounded,
                          color: _darkText,
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Search Icon
              Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 0,
                child: InkWell(
                  onTap: () => _showBreedSearchSheet(context, ref),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: hasBreedFilter ? _softCoral : const Color(0xFFE0E8E2),
                        width: hasBreedFilter ? 2.0 : 1.0,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.search_rounded,
                        color: hasBreedFilter ? _softCoral : _darkText,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 0,
                child: InkWell(
                  onTap: () => context.push('/nearby'),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFE0E8E2),
                        width: 1.0,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.location_on_outlined,
                        color: _darkText,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
