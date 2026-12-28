import 'package:flutter_test/flutter_test.dart';
import 'package:lab6/main.dart';

void main() {
  group('cartReducer', () {
    test('AddItem appends item without mutating original list', () {
      final initial = ['Apple'];
      final result = cartReducer(initial, AddItem('Banana'));

      expect(result, ['Apple', 'Banana']);
      expect(initial, ['Apple']);
    });

    test('RemoveItem removes all matching entries', () {
      final result = cartReducer(
        ['Apple', 'Banana', 'Apple'],
        RemoveItem('Apple'),
      );

      expect(result, ['Banana']);
    });

    test('RemoveItem leaves cart unchanged when item is absent', () {
      final result = cartReducer(['Apple'], RemoveItem('Orange'));

      expect(result, ['Apple']);
    });

    test('ClearCart empties the cart', () {
      final result = cartReducer(['Apple', 'Banana'], ClearCart());

      expect(result, isEmpty);
    });
  });

  group('CartStore', () {
    test('dispatch updates cart and notifies listeners', () {
      final store = CartStore();
      var notifications = 0;
      store.addListener(() => notifications++);

      store.dispatch(AddItem('Apple'));
      store.dispatch(AddItem('Banana'));
      store.dispatch(RemoveItem('Apple'));
      store.dispatch(ClearCart());

      expect(store.cart, isEmpty);
      expect(notifications, 4);
    });
  });
}
