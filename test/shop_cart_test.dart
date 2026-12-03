import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petmatee/features/auth/data/models/auth_state.dart';
import 'package:petmatee/features/auth/presentation/providers/auth_provider.dart';
import 'package:petmatee/features/shop/data/models/shop_models.dart';
import 'package:petmatee/features/shop/data/repositories/shop_repository.dart';
import 'package:petmatee/features/shop/presentation/providers/shop_providers.dart';
import 'package:petmatee/features/shop/presentation/widgets/shop_widgets.dart';

class _FakeShopRepository implements ShopRepository {
  final List<Map<String, dynamic>> _items = [];

  Map<String, dynamic> _productJson(String id, {int stock = 5}) => {
    'id': id,
    'name': 'Dog Chew Toy',
    'slug': 'dog-chew-toy',
    'basePrice': 500,
    'availableStock': stock,
    'status': 'ACTIVE',
    'isFeatured': false,
    'images': [],
    'variants': [],
  };

  @override
  Future<Map<String, dynamic>> cart() async {
    double subtotal = 0;
    int totalQuantity = 0;
    for (final item in _items) {
      final qty = item['quantity'] as int;
      final unit = (item['unitPrice'] as num).toDouble();
      item['lineSubtotal'] = unit * qty;
      subtotal += unit * qty;
      totalQuantity += qty;
    }
    return {
      'id': 'cart-1',
      'items': List<Map<String, dynamic>>.from(_items),
      'totalItems': _items.length,
      'totalQuantity': totalQuantity,
      'subtotal': subtotal,
    };
  }

  @override
  Future<void> addCart(
    String productId,
    int quantity, {
    String? variantId,
  }) async {
    final idx = _items.indexWhere(
      (i) =>
          (i['product'] as Map)['id'] == productId &&
          (i['variant']?['id']) == variantId,
    );
    if (idx >= 0) {
      _items[idx]['quantity'] = (_items[idx]['quantity'] as int) + quantity;
      return;
    }
    _items.add({
      'id': 'line-${_items.length + 1}',
      'product': _productJson(productId),
      'variant': null,
      'quantity': quantity,
      'unitPrice': 500,
      'lineSubtotal': 500 * quantity,
      'availableStock': 5,
      'available': true,
    });
  }

  @override
  Future<void> updateCart(String itemId, int quantity) async {
    final idx = _items.indexWhere((i) => i['id'] == itemId);
    if (idx >= 0) {
      _items[idx]['quantity'] = quantity;
    }
  }

  @override
  Future<void> removeCart(String itemId) async {
    _items.removeWhere((i) => i['id'] == itemId);
  }

  @override
  Future<void> clearCart() async {
    _items.clear();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState(status: AuthStatus.authenticated);
}

void main() {
  group('ShopCartNotifier & ShopCartState', () {
    test('add, increment, decrement, and remove update cart state', () async {
      final repo = _FakeShopRepository();
      final container = ProviderContainer(
        overrides: [shopRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(shopCartProvider.notifier);
      await notifier.load();
      expect(container.read(shopCartProvider).items, isEmpty);
      expect(container.read(shopCartProvider).totalCount, 0);

      await notifier.add('prod-1');
      var state = container.read(shopCartProvider);
      expect(state.totalCount, 1);
      expect(state.subtotal, 500);
      final line = state.lineForProduct('prod-1');
      expect(line, isNotNull);
      expect(line!.quantity, 1);

      await notifier.updateQuantity(line.id, 3);
      state = container.read(shopCartProvider);
      expect(state.totalCount, 3);
      expect(state.subtotal, 1500);
      expect(state.quantityForProduct('prod-1'), 3);

      await notifier.updateQuantity(line.id, 0);
      state = container.read(shopCartProvider);
      expect(state.items, isEmpty);
      expect(state.totalCount, 0);
    });
  });

  group('ShopProductCard & ShopFloatingCartBar widgets', () {
    const product = ShopProduct(
      id: 'prod-1',
      name: 'Dog Chew Toy',
      slug: 'dog-chew-toy',
      basePrice: 500,
      availableStock: 5,
      status: 'ACTIVE',
      isFeatured: false,
    );

    testWidgets(
      'shows Add to Cart initially, then inline stepper when added, and allows +/-',
      (tester) async {
        final repo = _FakeShopRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              shopRepositoryProvider.overrideWithValue(repo),
              authStateProvider.overrideWith(_FakeAuthNotifier.new),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 200,
                  height: 320,
                  child: ShopProductCard(product: product),
                ),
                bottomNavigationBar: const ShopFloatingCartBar(),
              ),
            ),
          ),
        );

        expect(find.text('Add to Cart'), findsOneWidget);
        expect(find.text('View Cart'), findsNothing);

        await tester.tap(find.text('Add to Cart'));
        await tester.pumpAndSettle();

        expect(find.text('Add to Cart'), findsNothing);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('1 item in cart'), findsOneWidget);
        expect(find.text('View Cart'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        expect(find.text('2'), findsOneWidget);
        expect(find.text('2 items in cart'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.remove));
        await tester.pumpAndSettle();
        expect(find.text('1'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.remove));
        await tester.pumpAndSettle();
        expect(find.text('Add to Cart'), findsOneWidget);
        expect(find.text('View Cart'), findsNothing);
      },
    );
  });
}
