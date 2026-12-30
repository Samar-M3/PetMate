import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Simple optimistic UI helper for swipe actions
class OptimisticSwipeHelper {
  /// Perform an optimistic swipe action
  static Future<void> performSwipe({
    required List<dynamic> items,
    required String itemId,
    required String action,
    required Future<void> Function() apiCall,
    required void Function(List<dynamic>) onItemsChanged,
    String? errorMessage,
  }) async {
    // Find the item and its index
    final index = items.indexWhere((item) => item.id == itemId);
    if (index == -1) return;

    final item = items[index];
    final newItems = List<dynamic>.from(items);
    newItems.removeAt(index);

    // 1. Apply optimistic update immediately
    onItemsChanged(newItems);

    try {
      // 2. Make API call
      await apiCall();
      // 3. Success - item stays removed (already reflected in UI)
    } catch (error) {
      // 4. Rollback on failure
      final rolledBackItems = List<dynamic>.from(newItems);
      rolledBackItems.insert(index, item);
      onItemsChanged(rolledBackItems);

      if (errorMessage != null) {
        // The calling widget should handle showing the error
        throw Exception(errorMessage);
      }
      rethrow;
    }
  }
}

/// Simple mixin for widgets that need optimistic updates
mixin OptimisticUIMixin<T extends StatefulWidget> on State<T> {
  /// Called when an optimistic update starts
  void onOptimisticUpdateStart() {}

  /// Called when the optimistic update is confirmed by server
  void onOptimisticUpdateConfirmed() {}

  /// Called when the optimistic update fails and needs rollback
  void onOptimisticUpdateRollback(Object error) {}

  /// Execute an action optimistically
  Future<void> runOptimistic({
    required Future<void> Function() apiCall,
    required void Function() optimisticUpdate,
    required void Function() rollback,
    String? errorMessage,
  }) async {
    // 1. Apply optimistic update immediately
    optimisticUpdate();
    onOptimisticUpdateStart();

    try {
      // 2. Make API call
      await apiCall();
      // 3. Confirm success
      onOptimisticUpdateConfirmed();
    } catch (error) {
      // 4. Rollback on failure
      rollback();
      onOptimisticUpdateRollback(error);
      if (mounted && errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Theme.of(context).colorScheme.error,
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => runOptimistic(
                apiCall: apiCall,
                optimisticUpdate: optimisticUpdate,
                rollback: rollback,
                errorMessage: errorMessage,
              ),
            ),
          ),
        );
      }
    }
  }
}

/// Simple optimistic state management using Riverpod's AsyncValue
/// Usage with a StateNotifierProvider:
/// ```dart
/// final myOptimisticProvider = StateNotifierProvider<OptimisticStateNotifier, AsyncValue>((ref) {
///   return OptimisticStateNotifier(const AsyncValue.loading());
/// });
/// 
/// class OptimisticStateNotifier extends StateNotifier<AsyncValue> {
///   OptimisticStateNotifier(AsyncValue initialState) : super(initialState);
///   
///   void setOptimistic(value) => state = AsyncValue.data(value);
///   void setLoading() => state = const AsyncValue.loading();
///   void setError(Object error, StackTrace stackTrace, previousValue) {
///     state = AsyncValue.error(error, stackTrace);
///     if (previousValue != null) {
///       Future.delayed(const Duration(seconds: 3), () {
///         state = AsyncValue.data(previousValue);
///       });
///     }
///   }
///   void confirm(value) => state = AsyncValue.data(value);
/// }
/// ```

/// Widget that shows different UI based on optimistic state
class OptimisticBuilder extends ConsumerWidget {
  final AsyncValue state;
  final Widget Function(BuildContext, dynamic) builder;
  final Widget Function(BuildContext)? loadingBuilder;
  final Widget Function(BuildContext, Object, StackTrace)? errorBuilder;
  final Widget Function(BuildContext, dynamic)? optimisticBuilder;

  const OptimisticBuilder({
    super.key,
    required this.state,
    required this.builder,
    this.loadingBuilder,
    this.errorBuilder,
    this.optimisticBuilder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return state.when(
      data: (data) {
        if (optimisticBuilder != null) {
          return optimisticBuilder!(context, data);
        }
        return builder(context, data);
      },
      loading: () => loadingBuilder?.call(context) ?? const Center(child: CircularProgressIndicator()),
      error: (error, stack) => errorBuilder?.call(context, error, stack) ??
          Center(child: Text('Error: $error')),
    );
  }
}