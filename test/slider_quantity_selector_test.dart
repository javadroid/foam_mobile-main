import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foam_mobile/core/provider/basket_provider.dart';
import 'package:foam_mobile/widgets/slider_quantity_selector.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 320, child: child),
        ),
      ),
    );
  }

  group('SliderQuantitySelector', () {
    testWidgets('tapping Add emits quantity 1', (tester) async {
      int latestQty = 0;

      await tester.pumpWidget(
        wrap(
          SliderQuantitySelector(
            quantity: 0,
            unitPrice: 1200,
            onChanged: (q) => latestQty = q,
          ),
        ),
      );

      expect(find.text('Add'), findsOneWidget);
      await tester.tap(find.text('Add'));
      await tester.pump();

      expect(latestQty, 1);
    });

    testWidgets('horizontal drag right on Add increases quantity by multiple units',
        (tester) async {
      int qty = 0;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => wrap(
            SliderQuantitySelector(
              quantity: qty,
              unitPrice: 1000,
              onChanged: (q) => setState(() => qty = q),
            ),
          ),
        ),
      );

      await tester.drag(find.text('Add'), const Offset(108, 0));
      await tester.pumpAndSettle();

      expect(qty, greaterThanOrEqualTo(3));
    });

    testWidgets('inline Slider updates quantity when quantity > 0',
        (tester) async {
      int qty = 2;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => wrap(
            SliderQuantitySelector(
              quantity: qty,
              unitPrice: 500,
              sliderMax: 20,
              showInlineSlider: true,
              onChanged: (q) => setState(() => qty = q),
            ),
          ),
        ),
      );

      expect(find.byType(Slider), findsOneWidget);
      final slider = tester.widget<Slider>(find.byType(Slider));
      slider.onChanged?.call(9);
      await tester.pump();

      expect(qty, 9);
      expect(find.text('Slide to adjust (9)'), findsOneWidget);
    });

    testWidgets('inline Slider auto-expands max when quantity reaches sliderMax',
        (tester) async {
      await tester.pumpWidget(
        wrap(
          SliderQuantitySelector(
            quantity: 20,
            sliderMax: 20,
            maxQuantity: 99,
            onChanged: (_) {},
          ),
        ),
      );

      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.max, greaterThan(20));
    });
  });

  group('BasketProvider deferred local state', () {
    test('setLocalQuantity updates items, totals, and unsynced flag locally',
        () {
      final provider = BasketProvider();

      provider.setLocalQuantity(
        categoryId: 'cat-1',
        quantity: 3,
        itemName: 'Dress Shirt',
        itemPrice: 1500,
      );
      provider.setLocalQuantity(
        categoryId: 'cat-2',
        quantity: 2,
        itemName: 'Trousers',
        itemPrice: 2000,
      );

      expect(provider.basketItems.length, 2);
      expect(provider.totalItems, 5);
      expect(provider.totalAmount, 3 * 1500 + 2 * 2000);
      expect(provider.hasUnsyncedChanges, isTrue);
      expect(provider.currentQuote, isNull);

      // Updating existing item replaces quantity in place
      provider.setLocalQuantity(categoryId: 'cat-1', quantity: 10);
      expect(provider.getQuantity('cat-1'), 10);
      expect(provider.totalItems, 12);
      expect(provider.totalAmount, 10 * 1500 + 2 * 2000);

      // Setting quantity to 0 removes the item
      provider.setLocalQuantity(categoryId: 'cat-1', quantity: 0);
      expect(provider.basketItems.length, 1);
      expect(provider.getQuantity('cat-1'), 0);
      expect(provider.totalItems, 2);
      expect(provider.totalAmount, 4000);

      provider.dispose();
    });

    test(
        'fetchQuote is a no-op while hasUnsyncedChanges is true so price never reverts',
        () async {
      final provider = BasketProvider();

      provider.setLocalQuantity(
        categoryId: 'cat-1',
        quantity: 4,
        itemName: 'Shirt',
        itemPrice: 1200,
      );

      expect(provider.totalAmount, 4800);
      expect(provider.hasUnsyncedChanges, isTrue);

      // Should return immediately without hitting the network or reverting subtotal
      await provider.fetchQuote();

      expect(provider.totalAmount, 4800);
      expect(provider.totalItems, 4);
      expect(provider.isQuoteLoading, isFalse);

      provider.dispose();
    });

    test('local fee estimates stay sane and zero out when basket is emptied',
        () {
      final provider = BasketProvider();

      provider.setLocalQuantity(
        categoryId: 'cat-1',
        quantity: 1,
        itemName: 'Socks',
        itemPrice: 1000,
      );
      expect(provider.localSubtotal, 1000);
      expect(provider.deliveryFee, 3000);
      expect(provider.serviceFee, 100);
      expect(provider.totalPrice, 4100);

      provider.setLocalQuantity(categoryId: 'cat-1', quantity: 5);
      expect(provider.localSubtotal, 5000);
      expect(provider.serviceFee, 300);
      expect(provider.totalPrice, 8300);

      provider.setLocalQuantity(categoryId: 'cat-1', quantity: 0);
      expect(provider.localSubtotal, 0);
      expect(provider.deliveryFee, 0);
      expect(provider.serviceFee, 0);
      expect(provider.totalPrice, 0);

      provider.dispose();
    });
  });
}
