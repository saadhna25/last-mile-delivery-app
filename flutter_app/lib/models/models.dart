class User {
  final String id;
  final String name;
  final String phone;
  final String role;

  User({required this.id, required this.name, required this.phone, required this.role});

  bool get isDriver => role == 'driver';
  bool get isCustomer => role == 'customer';

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] ?? json['_id'],
        name: json['name'],
        phone: json['phone'],
        role: json['role'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'role': role,
      };
}

class Address {
  final String street;
  final String city;
  final String state;
  final String postalCode;
  final double lat;
  final double lng;
  final String? formattedAddress;

  Address({
    required this.street,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.lat,
    required this.lng,
    this.formattedAddress,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        street: json['street'],
        city: json['city'],
        state: json['state'] ?? '',
        postalCode: json['postalCode'] ?? '',
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        formattedAddress: json['formattedAddress'],
      );

  Map<String, dynamic> toJson() => {
        'street': street,
        'city': city,
        'state': state,
        'postalCode': postalCode,
        'lat': lat,
        'lng': lng,
        'formattedAddress': formattedAddress,
      };

  String get displayAddress => formattedAddress ?? '$street, $city';
}

class Order {
  final String id;
  final String customerId;
  final String? driverId;
  final String status;
  final Address pickupAddress;
  final Address dropoffAddress;
  final String itemDescription;
  final String receiverName;
  final String receiverContact;
  final int? etaMinutes;
  final DateTime? etaCalculatedAt;
  final DateTime? deliveredAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  // Populated fields
  final String? customerName;
  final String? customerPhone;

  Order({
    required this.id,
    required this.customerId,
    this.driverId,
    required this.status,
    required this.pickupAddress,
    required this.dropoffAddress,
    required this.itemDescription,
    required this.receiverName,
    required this.receiverContact,
    this.etaMinutes,
    this.etaCalculatedAt,
    this.deliveredAt,
    required this.createdAt,
    required this.updatedAt,
    this.customerName,
    this.customerPhone,
  });

  bool get isCallingAllowed => status == 'pickedUp' || status == 'inTransit';
  bool get isActive => !['delivered'].contains(status);
  bool get isPending => status == 'pending';

  factory Order.fromJson(Map<String, dynamic> json) {
    final customer = json['customerId'];
    return Order(
      id: json['_id'] ?? json['id'],
      customerId: customer is Map ? customer['_id'] ?? customer['id'] : customer,
      driverId: json['driverId'] is Map ? json['driverId']['_id'] : json['driverId'],
      status: json['status'],
      pickupAddress: Address.fromJson(json['pickupAddress']),
      dropoffAddress: Address.fromJson(json['dropoffAddress']),
      itemDescription: json['itemDescription'],
      receiverName: json['receiverName'],
      receiverContact: json['receiverContact'],
      etaMinutes: json['etaMinutes'],
      etaCalculatedAt: json['etaCalculatedAt'] != null
          ? DateTime.parse(json['etaCalculatedAt'])
          : null,
      deliveredAt: json['deliveredAt'] != null
          ? DateTime.parse(json['deliveredAt'])
          : null,
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
      customerName: customer is Map ? customer['name'] : null,
      customerPhone: customer is Map ? customer['phone'] : null,
    );
  }
}

class DriverProfile {
  final String id;
  final String userId;
  final bool isActive;
  final bool isAvailable;
  final double? currentLat;
  final double? currentLng;
  final DateTime lastUpdatedAt;
  final int completedCount;

  DriverProfile({
    required this.id,
    required this.userId,
    required this.isActive,
    required this.isAvailable,
    this.currentLat,
    this.currentLng,
    required this.lastUpdatedAt,
    required this.completedCount,
  });

  factory DriverProfile.fromJson(Map<String, dynamic> json) => DriverProfile(
        id: json['_id'] ?? json['id'],
        userId: json['userId'] is Map ? json['userId']['_id'] : json['userId'],
        isActive: json['isActive'] ?? false,
        isAvailable: json['isAvailable'] ?? false,
        currentLat: json['currentLocation']?['lat']?.toDouble(),
        currentLng: json['currentLocation']?['lng']?.toDouble(),
        lastUpdatedAt: DateTime.parse(json['lastUpdatedAt'] ?? DateTime.now().toIso8601String()),
        completedCount: (json['completedMissions'] as List?)?.length ?? 0,
      );
}

class OrderHistory {
  final String id;
  final String orderId;
  final String receiverName;
  final String? etaGiven;
  final DateTime? actualDeliveryTime;
  final DateTime completedAt;
  final String? pickupAddress;
  final String? dropoffAddress;
  final String? itemDescription;

  OrderHistory({
    required this.id,
    required this.orderId,
    required this.receiverName,
    this.etaGiven,
    this.actualDeliveryTime,
    required this.completedAt,
    this.pickupAddress,
    this.dropoffAddress,
    this.itemDescription,
  });

  factory OrderHistory.fromJson(Map<String, dynamic> json) => OrderHistory(
        id: json['_id'] ?? json['id'],
        orderId: json['orderId'],
        receiverName: json['receiverName'],
        etaGiven: json['etaGiven']?.toString(),
        actualDeliveryTime: json['actualDeliveryTime'] != null
            ? DateTime.parse(json['actualDeliveryTime'])
            : null,
        completedAt: DateTime.parse(json['completedAt']),
        pickupAddress: json['pickupAddress']?['formattedAddress'],
        dropoffAddress: json['dropoffAddress']?['formattedAddress'],
        itemDescription: json['itemDescription'],
      );
}
