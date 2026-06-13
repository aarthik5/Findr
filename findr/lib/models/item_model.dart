import 'package:cloud_firestore/cloud_firestore.dart';

enum ItemCategory {
  electronics('Electronics'),
  documents('Documents'),
  accessories('Accessories'),
  books('Books'),
  keys('Keys'),
  other('Other');

  final String label;
  const ItemCategory(this.label);

  static ItemCategory fromString(String value) {
    return ItemCategory.values.firstWhere(
      (e) => e.label.toLowerCase() == value.toLowerCase(),
      orElse: () => ItemCategory.other,
    );
  }
}

enum ItemStatus {
  available('available'),
  claimed('claimed'),
  returned('returned'),
  fraudReported('fraud_reported');

  final String value;
  const ItemStatus(this.value);

  static ItemStatus fromString(String value) {
    return ItemStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ItemStatus.available,
    );
  }
}

class ItemModel {
  final String itemId;
  final String finderId;
  final String category;
  final String description;
  final String photoUrl;
  final double latitude;
  final double longitude;
  final String building;
  final String status;
  final Timestamp createdAt;

  ItemModel({
    required this.itemId,
    required this.finderId,
    required this.category,
    required this.description,
    this.photoUrl = '',
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.building = '',
    this.status = 'available',
    Timestamp? createdAt,
  }) : createdAt = createdAt ?? Timestamp.now();

  factory ItemModel.fromJson(Map<String, dynamic> json) {
    return ItemModel(
      itemId: json['itemId'] ?? '',
      finderId: json['finderId'] ?? '',
      category: json['category'] ?? 'Other',
      description: json['description'] ?? '',
      photoUrl: json['photoUrl'] ?? '',
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      building: json['building'] ?? '',
      status: json['status'] ?? 'available',
      createdAt: json['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'itemId': itemId,
      'finderId': finderId,
      'category': category,
      'description': description,
      'photoUrl': photoUrl,
      'latitude': latitude,
      'longitude': longitude,
      'building': building,
      'status': status,
      'createdAt': createdAt,
    };
  }

  ItemModel copyWith({
    String? itemId,
    String? finderId,
    String? category,
    String? description,
    String? photoUrl,
    double? latitude,
    double? longitude,
    String? building,
    String? status,
    Timestamp? createdAt,
  }) {
    return ItemModel(
      itemId: itemId ?? this.itemId,
      finderId: finderId ?? this.finderId,
      category: category ?? this.category,
      description: description ?? this.description,
      photoUrl: photoUrl ?? this.photoUrl,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      building: building ?? this.building,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  ItemCategory get categoryEnum => ItemCategory.fromString(category);
  ItemStatus get statusEnum => ItemStatus.fromString(status);
}
