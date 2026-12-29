class UserModel {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final bool phoneVerified;
  final String role;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.phoneVerified = false,
    required this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      phone: json['phone'] as String?,
      phoneVerified: json['phoneVerified'] == true,
      role: (json['role'] as String?) ?? 'CUSTOMER',
    );
  }
}

class CityModel {
  final String id;
  final String name;
  final int deliveryCharge;

  const CityModel({
    required this.id,
    required this.name,
    required this.deliveryCharge,
  });

  factory CityModel.fromJson(Map<String, dynamic> json) {
    return CityModel(
      id: json['id'] as String,
      name: json['name'] as String,
      deliveryCharge: (json['deliveryCharge'] as num?)?.toInt() ?? 0,
    );
  }
}

class BannerModel {
  final String id;
  final String title;
  final String imageUrl;
  final String? targetBranchId;

  const BannerModel({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.targetBranchId,
  });

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    return BannerModel(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? '',
      imageUrl: (json['imageUrl'] as String?) ?? '',
      targetBranchId: json['targetBranchId'] as String?,
    );
  }
}

class OpeningHourSlot {
  final String open;
  final String close;

  const OpeningHourSlot({required this.open, required this.close});

  factory OpeningHourSlot.fromJson(Map<String, dynamic> json) {
    return OpeningHourSlot(
      open: (json['open'] as String?) ?? '',
      close: (json['close'] as String?) ?? '',
    );
  }
}

class BranchModel {
  final String id;
  final String cityId;
  final String name;
  final String? description;
  final String? imageUrl;
  final String? featuredImageUrl;
  final String address;
  final String phone;
  final bool isOpen;
  final bool isDelayed;
  final CityModel? city;
  final double? latitude;
  final double? longitude;
  final double? distanceKm;
  final int? deliveryCharge;
  final double deliveryRadiusKm;
  final int perKmCharge;
  final List<OpeningHourSlot> openingHours;
  final List<String> matchedCategories;
  final bool isStarRated;
  final bool isPureVeg;
  final bool isSeafood;
  final bool isSweets;

  const BranchModel({
    required this.id,
    required this.cityId,
    required this.name,
    this.description,
    this.imageUrl,
    this.featuredImageUrl,
    required this.address,
    required this.phone,
    required this.isOpen,
    this.isDelayed = false,
    this.city,
    this.latitude,
    this.longitude,
    this.distanceKm,
    this.deliveryCharge,
    this.deliveryRadiusKm = 5,
    this.perKmCharge = 15,
    this.openingHours = const [],
    this.matchedCategories = const [],
    this.isStarRated = false,
    this.isPureVeg = false,
    this.isSeafood = false,
    this.isSweets = false,
  });

  factory BranchModel.fromJson(Map<String, dynamic> json) {
    final rawHours = (json['openingHours'] as List<dynamic>?) ?? [];
    final rawCats = (json['matchedCategories'] as List<dynamic>?) ?? [];
    return BranchModel(
      id: json['id'] as String,
      cityId: (json['cityId'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      featuredImageUrl: json['featuredImageUrl'] as String?,
      address: (json['address'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      isOpen: (json['isOpen'] as bool?) ?? true,
      isDelayed: json['isDelayed'] == true,
      city: json['city'] != null
          ? CityModel.fromJson(json['city'] as Map<String, dynamic>)
          : null,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      deliveryCharge: (json['deliveryCharge'] as num?)?.toInt(),
      deliveryRadiusKm: (json['deliveryRadiusKm'] as num?)?.toDouble() ?? 5,
      perKmCharge: (json['perKmCharge'] as num?)?.toInt() ?? 15,
      openingHours: rawHours
          .whereType<Map<String, dynamic>>()
          .map(OpeningHourSlot.fromJson)
          .toList(),
      matchedCategories: rawCats.whereType<String>().toList(),
      isStarRated: json['isStarRated'] == true,
      isPureVeg: json['isPureVeg'] == true,
      isSeafood: json['isSeafood'] == true,
      isSweets: json['isSweets'] == true,
    );
  }
}

class CategoryModel {
  final String id;
  final String name;

  const CategoryModel({required this.id, required this.name});

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
    );
  }
}

class MenuItemModel {
  final String id;
  final String branchId;
  final String categoryId;
  final String categoryName;
  final String name;
  final String? description;
  final String? imageUrl;
  final int price;
  final bool isVeg;
  final bool isAvailable;

  const MenuItemModel({
    required this.id,
    required this.branchId,
    required this.categoryId,
    required this.categoryName,
    required this.name,
    this.description,
    this.imageUrl,
    required this.price,
    required this.isVeg,
    required this.isAvailable,
  });

  factory MenuItemModel.fromJson(Map<String, dynamic> json) {
    final cat = json['category'] as Map<String, dynamic>?;
    return MenuItemModel(
      id: json['id'] as String,
      branchId: (json['branchId'] as String?) ?? '',
      categoryId: (json['categoryId'] as String?) ?? (cat?['id'] as String? ?? ''),
      categoryName: (cat?['name'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      price: (json['price'] as num?)?.toInt() ?? 0,
      isVeg: (json['isVeg'] as bool?) ?? true,
      isAvailable: (json['isAvailable'] as bool?) ?? true,
    );
  }
}

class CustomerAddressModel {
  final String id;
  final String cityId;
  final String cityName;
  final int cityDeliveryCharge;
  final String label;
  final String addressLine;
  final String? landmark;
  final String contactPhone;
  final double? latitude;
  final double? longitude;
  final bool isDefault;

  const CustomerAddressModel({
    required this.id,
    required this.cityId,
    required this.cityName,
    required this.cityDeliveryCharge,
    required this.label,
    required this.addressLine,
    this.landmark,
    required this.contactPhone,
    this.latitude,
    this.longitude,
    required this.isDefault,
  });

  factory CustomerAddressModel.fromJson(Map<String, dynamic> json) {
    final city = json['city'] as Map<String, dynamic>?;
    return CustomerAddressModel(
      id: json['id'] as String,
      cityId: (json['cityId'] as String?) ?? '',
      cityName: (city?['name'] as String?) ?? '',
      cityDeliveryCharge: (city?['deliveryCharge'] as num?)?.toInt() ?? 0,
      label: (json['label'] as String?) ?? 'Home',
      addressLine: (json['addressLine'] as String?) ?? '',
      landmark: json['landmark'] as String?,
      contactPhone: (json['contactPhone'] as String?) ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isDefault: (json['isDefault'] as bool?) ?? false,
    );
  }

  String get formattedAddress {
    if (landmark != null && landmark!.trim().isNotEmpty) {
      return '$addressLine (Near ${landmark!.trim()}), $cityName';
    }
    return '$addressLine, $cityName';
  }
}

class OrderItemModel {
  final String id;
  final String itemName;
  final int unitPrice;
  final int quantity;
  final int lineTotal;
  final bool isVeg;
  final String? imageUrl;

  const OrderItemModel({
    required this.id,
    required this.itemName,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
    required this.isVeg,
    this.imageUrl,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    final menuItem = json['menuItem'] as Map<String, dynamic>?;
    return OrderItemModel(
      id: (json['id'] as String?) ?? '',
      itemName: (json['itemName'] as String?) ?? '',
      unitPrice: (json['unitPrice'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      lineTotal: (json['lineTotal'] as num?)?.toInt() ?? 0,
      isVeg: (json['isVeg'] as bool?) ?? true,
      imageUrl: menuItem?['imageUrl'] as String?,
    );
  }
}

class OrderModel {
  final String id;
  final String orderCode;
  final String? groupCode;
  final String branchId;
  final String branchName;
  final String? branchImageUrl;
  final String? branchPhone;
  final String cityName;
  final String deliveryAddress;
  final String contactPhone;
  final String? deliveryInstructions;
  final int subtotal;
  final int deliveryCharge;
  final int totalAmount;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final String? rejectReason;
  final String? cancelReason;
  final DateTime placedAt;
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.orderCode,
    this.groupCode,
    required this.branchId,
    required this.branchName,
    this.branchImageUrl,
    this.branchPhone,
    required this.cityName,
    required this.deliveryAddress,
    required this.contactPhone,
    this.deliveryInstructions,
    required this.subtotal,
    required this.deliveryCharge,
    required this.totalAmount,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    this.rejectReason,
    this.cancelReason,
    required this.placedAt,
    required this.items,
  });

  bool get isActive =>
      !['DELIVERED', 'REJECTED', 'CANCELLED'].contains(status);

  bool get canCancel => status == 'PLACED';

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final branch = json['branch'] as Map<String, dynamic>?;
    final city = json['city'] as Map<String, dynamic>?;
    final rawItems = (json['items'] as List<dynamic>?) ?? [];
    return OrderModel(
      id: json['id'] as String,
      orderCode: (json['orderCode'] as String?) ?? '',
      groupCode: json['groupCode'] as String?,
      branchId: (json['branchId'] as String?) ?? (branch?['id'] as String? ?? ''),
      branchName: (branch?['name'] as String?) ?? 'Restaurant',
      branchImageUrl: branch?['imageUrl'] as String?,
      branchPhone: branch?['phone'] as String?,
      cityName: (city?['name'] as String?) ?? '',
      deliveryAddress: (json['deliveryAddress'] as String?) ?? '',
      contactPhone: (json['contactPhone'] as String?) ?? '',
      deliveryInstructions: json['deliveryInstructions'] as String?,
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      deliveryCharge: (json['deliveryCharge'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? 'PLACED',
      paymentMethod: (json['paymentMethod'] as String?) ?? 'COD',
      paymentStatus: (json['paymentStatus'] as String?) ?? 'PENDING',
      rejectReason: json['rejectReason'] as String?,
      cancelReason: json['cancelReason'] as String?,
      placedAt: DateTime.tryParse((json['placedAt'] as String?) ?? '') ??
          DateTime.now(),
      items: rawItems
          .map((e) => OrderItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PlatformSettingsModel {
  final int minimumOrderAmount;
  final int defaultDeliveryCharge;
  final String supportPhone;
  final String supportWhatsapp;
  final String supportEmail;
  final String aboutText;
  final bool isAppDown;
  final String appDownMessage;

  const PlatformSettingsModel({
    this.minimumOrderAmount = 0,
    this.defaultDeliveryCharge = 0,
    this.supportPhone = '',
    this.supportWhatsapp = '',
    this.supportEmail = '',
    this.aboutText = '',
    this.isAppDown = false,
    this.appDownMessage =
        'We are temporarily closed for maintenance. Please check back shortly.',
  });

  factory PlatformSettingsModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PlatformSettingsModel();
    final msg = (json['appDownMessage'] as String?)?.trim();
    return PlatformSettingsModel(
      minimumOrderAmount: (json['minimumOrderAmount'] as num?)?.toInt() ?? 0,
      defaultDeliveryCharge:
          (json['defaultDeliveryCharge'] as num?)?.toInt() ?? 0,
      supportPhone: (json['supportPhone'] as String?) ?? '',
      supportWhatsapp: (json['supportWhatsapp'] as String?) ?? '',
      supportEmail: (json['supportEmail'] as String?) ?? '',
      aboutText: (json['aboutText'] as String?) ?? '',
      isAppDown: json['isAppDown'] == true,
      appDownMessage: (msg != null && msg.isNotEmpty)
          ? msg
          : 'We are temporarily closed for maintenance. Please check back shortly.',
    );
  }
}

class LegalSection {
  final String heading;
  final String body;

  const LegalSection({required this.heading, required this.body});

  factory LegalSection.fromJson(Map<String, dynamic> json) {
    return LegalSection(
      heading: (json['heading'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
    );
  }
}

class LegalDocModel {
  final String title;
  final String lastUpdated;
  final List<LegalSection> sections;

  const LegalDocModel({
    required this.title,
    required this.lastUpdated,
    required this.sections,
  });

  factory LegalDocModel.fromJson(Map<String, dynamic>? json, String fallbackTitle) {
    if (json == null) {
      return LegalDocModel(title: fallbackTitle, lastUpdated: '', sections: const []);
    }
    final raw = (json['sections'] as List<dynamic>?) ?? [];
    return LegalDocModel(
      title: (json['title'] as String?) ?? fallbackTitle,
      lastUpdated: (json['lastUpdated'] as String?) ?? '',
      sections: raw
          .map((s) => LegalSection.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }
}
