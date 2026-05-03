// Enum for different types of catalog items
enum CatalogItemType {
  laptop,
  desktop,
  phone,
  tablet,
  monitor,
  keyboard,
  mouse,
  headset,
  furniture,
  vehicle,
  other
}

// Enum for the status of catalog items
enum CatalogItemStatus {
  available,
  assigned,
  inMaintenance,
  retired
}

// Catalog Item model
class CatalogItem {
  final String id;
  final String name;
  final String? description;
  final CatalogItemType type;
  final String? serialNumber;
  final String? assetTag;
  final DateTime? purchaseDate;
  final double? purchasePrice;
  final String? vendor;
  final String? model;
  final String? manufacturer;
  final DateTime? warrantyExpiry;
  final CatalogItemStatus status;
  final String? assignedTo; // Employee ID if assigned
  final DateTime? assignedAt;
  final DateTime? lastMaintenanceDate;
  final String? location;
  final Map<String, dynamic> additionalDetails;
  final DateTime createdAt;
  final DateTime updatedAt;

  CatalogItem({
    required this.id,
    required this.name,
    this.description,
    required this.type,
    this.serialNumber,
    this.assetTag,
    this.purchaseDate,
    this.purchasePrice,
    this.vendor,
    this.model,
    this.manufacturer,
    this.warrantyExpiry,
    required this.status,
    this.assignedTo,
    this.assignedAt,
    this.lastMaintenanceDate,
    this.location,
    this.additionalDetails = const {},
    required this.createdAt,
    required this.updatedAt,
  });

  /// Whether the item is currently assigned to an employee
  bool get isAssigned => assignedTo != null && status == CatalogItemStatus.assigned;

  /// Whether the item is available for assignment
  bool get isAvailable => status == CatalogItemStatus.available;

  /// Whether the warranty is still valid
  bool get hasValidWarranty {
    if (warrantyExpiry == null) return false;
    return warrantyExpiry!.isAfter(DateTime.now());
  }

  /// Time since purchase
  Duration? get age {
    if (purchaseDate == null) return null;
    return DateTime.now().difference(purchaseDate!);
  }

  /// Formatted name with asset tag if available
  String get displayName => assetTag != null ? '$name ($assetTag)' : name;

  /// Create a copy of this CatalogItem with updated values
  CatalogItem copyWith({
    String? id,
    String? name,
    String? description,
    CatalogItemType? type,
    String? serialNumber,
    String? assetTag,
    DateTime? purchaseDate,
    double? purchasePrice,
    String? vendor,
    String? model,
    String? manufacturer,
    DateTime? warrantyExpiry,
    CatalogItemStatus? status,
    String? assignedTo,
    DateTime? assignedAt,
    DateTime? lastMaintenanceDate,
    String? location,
    Map<String, dynamic>? additionalDetails,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      serialNumber: serialNumber ?? this.serialNumber,
      assetTag: assetTag ?? this.assetTag,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      vendor: vendor ?? this.vendor,
      model: model ?? this.model,
      manufacturer: manufacturer ?? this.manufacturer,
      warrantyExpiry: warrantyExpiry ?? this.warrantyExpiry,
      status: status ?? this.status,
      assignedTo: assignedTo ?? this.assignedTo,
      assignedAt: assignedAt ?? this.assignedAt,
      lastMaintenanceDate: lastMaintenanceDate ?? this.lastMaintenanceDate,
      location: location ?? this.location,
      additionalDetails: additionalDetails ?? this.additionalDetails,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Convert the CatalogItem to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type.name,
      'serialNumber': serialNumber,
      'assetTag': assetTag,
      'purchaseDate': purchaseDate?.toIso8601String(),
      'purchasePrice': purchasePrice,
      'vendor': vendor,
      'model': model,
      'manufacturer': manufacturer,
      'warrantyExpiry': warrantyExpiry?.toIso8601String(),
      'status': status.name,
      'assignedTo': assignedTo,
      'assignedAt': assignedAt?.toIso8601String(),
      'lastMaintenanceDate': lastMaintenanceDate?.toIso8601String(),
      'location': location,
      'additionalDetails': additionalDetails,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Create a CatalogItem from a JSON map
  factory CatalogItem.fromJson(Map<String, dynamic> json) {
    return CatalogItem(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      type: CatalogItemType.values.firstWhere((e) => e.name == json['type']),
      serialNumber: json['serialNumber'],
      assetTag: json['assetTag'],
      purchaseDate: json['purchaseDate'] != null ? DateTime.parse(json['purchaseDate']) : null,
      purchasePrice: json['purchasePrice'] != null ? (json['purchasePrice'] as num).toDouble() : null,
      vendor: json['vendor'],
      model: json['model'],
      manufacturer: json['manufacturer'],
      warrantyExpiry: json['warrantyExpiry'] != null ? DateTime.parse(json['warrantyExpiry']) : null,
      status: CatalogItemStatus.values.firstWhere((e) => e.name == json['status']),
      assignedTo: json['assignedTo'],
      assignedAt: json['assignedAt'] != null ? DateTime.parse(json['assignedAt']) : null,
      lastMaintenanceDate: json['lastMaintenanceDate'] != null ? DateTime.parse(json['lastMaintenanceDate']) : null,
      location: json['location'],
      additionalDetails: Map<String, dynamic>.from(json['additionalDetails'] ?? {}),
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}
