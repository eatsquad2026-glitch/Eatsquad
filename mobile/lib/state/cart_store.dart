import 'package:flutter/foundation.dart';
import '../models/models.dart';

class CartLineItem {
  final MenuItemModel item;
  int quantity;

  CartLineItem({required this.item, this.quantity = 1});

  int get lineTotal => item.price * quantity;
}

class CartStore extends ChangeNotifier {
  BranchModel? _branch;
  int _cityDeliveryCharge = 0;
  final Map<String, CartLineItem> _items = {};

  BranchModel? get branch => _branch;
  int get cityDeliveryCharge => _cityDeliveryCharge;
  List<CartLineItem> get items => _items.values.toList();
  bool get isEmpty => _items.isEmpty;

  int get totalQuantity =>
      _items.values.fold(0, (sum, entry) => sum + entry.quantity);

  int get subtotal =>
      _items.values.fold(0, (sum, entry) => sum + entry.lineTotal);

  int get totalAmount => isEmpty ? 0 : subtotal + _cityDeliveryCharge;

  int quantityOf(String menuItemId) => _items[menuItemId]?.quantity ?? 0;

  bool hasConflictWithBranch(String branchId) {
    return _branch != null && _items.isNotEmpty && _branch!.id != branchId;
  }

  void addItem({
    required BranchModel branch,
    required int deliveryCharge,
    required MenuItemModel item,
    bool forceReplaceBranch = false,
  }) {
    if (hasConflictWithBranch(branch.id)) {
      if (!forceReplaceBranch) {
        return;
      }
      _items.clear();
    }

    _branch = branch;
    _cityDeliveryCharge = deliveryCharge;

    final existing = _items[item.id];
    if (existing != null) {
      existing.quantity += 1;
    } else {
      _items[item.id] = CartLineItem(item: item, quantity: 1);
    }
    notifyListeners();
  }

  void increment(String menuItemId) {
    final existing = _items[menuItemId];
    if (existing == null) return;
    existing.quantity += 1;
    notifyListeners();
  }

  void decrement(String menuItemId) {
    final existing = _items[menuItemId];
    if (existing == null) return;
    if (existing.quantity <= 1) {
      _items.remove(menuItemId);
    } else {
      existing.quantity -= 1;
    }
    if (_items.isEmpty) {
      _branch = null;
    }
    notifyListeners();
  }

  void removeItem(String menuItemId) {
    _items.remove(menuItemId);
    if (_items.isEmpty) {
      _branch = null;
    }
    notifyListeners();
  }

  void updateDeliveryCharge(int charge) {
    _cityDeliveryCharge = charge;
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _branch = null;
    notifyListeners();
  }
}
