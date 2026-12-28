import 'package:flutter/material.dart';

// 1. Actions
abstract class CartAction {}

class AddItem extends CartAction {
  final String name;
  AddItem(this.name);
}

class RemoveItem extends CartAction {
  final String name;
  RemoveItem(this.name);
}

class ClearCart extends CartAction {}

// 2. Reducer
List<String> cartReducer(List<String> cart, CartAction action) {
  if (action is AddItem) {
    return [...cart, action.name];
  }
  if (action is RemoveItem) {
    return cart.where((n) => n != action.name).toList();
  }
  if (action is ClearCart) {
    return [];
  }
  return cart;
}

// 3. Store
class CartStore extends ChangeNotifier {
  List<String> cart = [];

  void dispatch(CartAction action) {
    cart = cartReducer(cart, action);
    notifyListeners();
  }
}

// 4. Context API (Provider)
class CartProvider extends InheritedNotifier<CartStore> {
  const CartProvider({
    super.key,
    required CartStore store,
    required super.child,
  }) : super(notifier: store);

  static CartStore of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<CartProvider>()!
        .notifier!;
  }
}

// 5. App Entry Point
void main() {
  runApp(
    CartProvider(
      store: CartStore(),
      child: const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: CartScreen(),
      ),
    ),
  );
}

// 6. UI
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = CartProvider.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('${store.cart.length} items'),
        actions: [
          TextButton(
            onPressed: () => store.dispatch(ClearCart()),
            child: const Text('Clear'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: store.cart.isEmpty
                ? const Center(child: Text('Cart is empty'))
                : ListView(
                    children: [
                      for (final item in store.cart)
                        ListTile(
                          title: Text(item),
                          trailing: TextButton(
                            onPressed: () => store.dispatch(RemoveItem(item)),
                            child: const Text('Remove'),
                          ),
                        ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () => store.dispatch(AddItem('Apple')),
                  child: const Text('Add Apple'),
                ),
                ElevatedButton(
                  onPressed: () => store.dispatch(AddItem('Banana')),
                  child: const Text('Add Banana'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
