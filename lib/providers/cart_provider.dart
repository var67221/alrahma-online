import 'package:flutter/material.dart';

class CartProvider with ChangeNotifier {
  final List<Map<String, dynamic>> _items = [];

  List<Map<String, dynamic>> get items => _items;

  int get itemCount => _items.length;

  double get totalPrice {
    double total = 0;
    for (var item in _items) {
      final price = double.tryParse(item['price']?.toString() ?? '0') ?? 0;
      final qty = item['quantity'] ?? 1;
      total += price * qty;
    }
    return total;
  }

  void addItem(Map<String, dynamic> product) {
    // Check if product already exists in cart
    final existingIndex =
        _items.indexWhere((item) => item['id'] == product['id']);

    if (existingIndex >= 0) {
      // Increase quantity
      _items[existingIndex]['quantity'] =
          (_items[existingIndex]['quantity'] ?? 1) + 1;
    } else {
      // Add new item with quantity 1
      _items.add({...product, 'quantity': 1});
    }
    notifyListeners();
  }

  void removeItem(int index) {
    if (index >= 0 && index < _items.length) {
      _items.removeAt(index);
      notifyListeners();
    }
  }

  void updateQuantity(int index, int quantity) {
    if (index >= 0 && index < _items.length && quantity > 0) {
      _items[index]['quantity'] = quantity;
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
