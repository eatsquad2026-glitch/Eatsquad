import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../models/models.dart';

class CartLineItem {
  final MenuItemModel item;
  int quantity;

  CartLineItem({required this.item, this.quantity = 1});

  int get lineTotal => item.price * quantity;
}

class BranchCartGroup {
  final BranchModel branch;
  int deliveryCharge;
  final Map<String, CartLineItem> itemsMap = {};

  BranchCartGroup({required this.branch, required this.deliveryCharge});

  List<CartLineItem> get items => itemsMap.values.toList();
  bool get isEmpty => itemsMap.isEmpty;

  int get totalQuantity =>
      itemsMap.values.fold(0, (sum, entry) => sum + entry.quantity);

  int get subtotal =>
      itemsMap.values.fold(0, (sum, entry) => sum + entry.lineTotal);

  int get totalAmount => isEmpty ? 0 : subtotal + deliveryCharge;
}

class CartStore extends ChangeNotifier {
  final Map<String, BranchCartGroup> _groups = {};

  List<BranchCartGroup> get groups =>
      _groups.values.where((g) => !g.isEmpty).toList();

  BranchModel? get branch => groups.isNotEmpty ? groups.first.branch : null;

  int get cityDeliveryCharge =>
      groups.fold(0, (sum, g) => sum + g.deliveryCharge);

  List<CartLineItem> get items =>
      groups.expand((g) => g.items).toList();

  bool get isEmpty => groups.isEmpty;

  int get totalQuantity =>
      groups.fold(0, (sum, g) => sum + g.totalQuantity);

  int get subtotal =>
      groups.fold(0, (sum, g) => sum + g.subtotal);

  int get totalAmount =>
      groups.fold(0, (sum, g) => sum + g.totalAmount);

  int quantityOf(String menuItemId) {
    for (final group in _groups.values) {
      final line = group.itemsMap[menuItemId];
      if (line != null) return line.quantity;
    }
    return 0;
  }

  /// Multi-hotel cart is enabled, so adding from another branch never conflicts.
  bool hasConflictWithBranch(String branchId) => false;

  void addItem({
    required BranchModel branch,
    required int deliveryCharge,
    required MenuItemModel item,
    bool forceReplaceBranch = false,
  }) {
    if (forceReplaceBranch) {
      _groups.clear();
    }

    final group = _groups.putIfAbsent(
      branch.id,
      () => BranchCartGroup(branch: branch, deliveryCharge: deliveryCharge),
    );
    group.deliveryCharge = deliveryCharge;

    final existing = group.itemsMap[item.id];
    if (existing != null) {
      existing.quantity += 1;
    } else {
      group.itemsMap[item.id] = CartLineItem(item: item, quantity: 1);
    }
    notifyListeners();
  }

  void increment(String menuItemId) {
    for (final group in _groups.values) {
      final existing = group.itemsMap[menuItemId];
      if (existing != null) {
        existing.quantity += 1;
        notifyListeners();
        return;
      }
    }
  }

  void decrement(String menuItemId) {
    String? emptyBranchId;
    for (final entry in _groups.entries) {
      final existing = entry.value.itemsMap[menuItemId];
      if (existing != null) {
        if (existing.quantity <= 1) {
          entry.value.itemsMap.remove(menuItemId);
        } else {
          existing.quantity -= 1;
        }
        if (entry.value.isEmpty) {
          emptyBranchId = entry.key;
        }
        if (emptyBranchId != null) {
          _groups.remove(emptyBranchId);
        }
        notifyListeners();
        return;
      }
    }
  }

  void removeItem(String menuItemId) {
    String? emptyBranchId;
    for (final entry in _groups.entries) {
      if (entry.value.itemsMap.remove(menuItemId) != null) {
        if (entry.value.isEmpty) {
          emptyBranchId = entry.key;
        }
        break;
      }
    }
    if (emptyBranchId != null) {
      _groups.remove(emptyBranchId);
    }
    notifyListeners();
  }

  /// Recalculates every restaurant group's delivery fee using Haversine distance
  /// from [userLat],[userLng] to that restaurant's pin × perKmCharge, matching backend geo.ts.
  void recalculateDeliveryCharges(double? userLat, double? userLng) {
    if (userLat == null || userLng == null) return;
    bool changed = false;
    for (final group in _groups.values) {
      final bLat = group.branch.latitude;
      final bLng = group.branch.longitude;
      if (bLat != null && bLng != null) {
        final distKm = _haversineKm(userLat, userLng, bLat, bLng);
        final rate = group.branch.perKmCharge > 0
            ? group.branch.perKmCharge
            : (group.branch.city?.deliveryCharge ?? 20);
        final nextFee = math.max(0, (distKm * rate).round());
        if (group.deliveryCharge != nextFee) {
          group.deliveryCharge = nextFee;
          changed = true;
        }
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  static double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    double toRad(double deg) => deg * math.pi / 180.0;
    const r = 6371.0;
    final dLat = toRad(lat2 - lat1);
    final dLon = toRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(toRad(lat1)) *
            math.cos(toRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  void clearBranch(String branchId) {
    _groups.remove(branchId);
    notifyListeners();
  }

  void clear() {
    _groups.clear();
    notifyListeners();
  }
}
