class SparePart {
  final String id;
  final String name;
  final String partNumber; // OEM or SKU
  final String category; // Engine, Brakes, Transmission, Electrical, Body, Suspension
  final List<String> compatibleVehicles; // e.g. ["Hero Splendor Plus", "Hero Passion Pro"]
  final String rackId; // e.g. "RACK-A"
  final int shelfNumber; // e.g. 2
  final String boxNumber; // e.g. "BOX-A04"
  int quantity;
  final double price; // in local currency (INR)
  final String description;
  final String? imagePath;
  final List<String> keywords;

  SparePart({
    required this.id,
    required this.name,
    required this.partNumber,
    required this.category,
    required this.compatibleVehicles,
    required this.rackId,
    required this.shelfNumber,
    required this.boxNumber,
    required this.quantity,
    required this.price,
    this.description = '',
    this.imagePath,
    this.keywords = const [],
  });

  String get locationString => '$rackId > Shelf $shelfNumber > $boxNumber';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'partNumber': partNumber,
        'category': category,
        'compatibleVehicles': compatibleVehicles,
        'rackId': rackId,
        'shelfNumber': shelfNumber,
        'boxNumber': boxNumber,
        'quantity': quantity,
        'price': price,
        'description': description,
        'imagePath': imagePath,
        'keywords': keywords,
      };

  factory SparePart.fromJson(Map<String, dynamic> json) => SparePart(
        id: json['id'] as String,
        name: json['name'] as String,
        partNumber: json['partNumber'] as String,
        category: json['category'] as String,
        compatibleVehicles: List<String>.from(json['compatibleVehicles'] ?? []),
        rackId: json['rackId'] as String,
        shelfNumber: json['shelfNumber'] as int,
        boxNumber: json['boxNumber'] as String,
        quantity: json['quantity'] as int,
        price: (json['price'] as num).toDouble(),
        description: json['description'] as String? ?? '',
        imagePath: json['imagePath'] as String?,
        keywords: List<String>.from(json['keywords'] ?? []),
      );

  SparePart copyWith({
    String? id,
    String? name,
    String? partNumber,
    String? category,
    List<String>? compatibleVehicles,
    String? rackId,
    int? shelfNumber,
    String? boxNumber,
    int? quantity,
    double? price,
    String? description,
    String? imagePath,
    List<String>? keywords,
  }) {
    return SparePart(
      id: id ?? this.id,
      name: name ?? this.name,
      partNumber: partNumber ?? this.partNumber,
      category: category ?? this.category,
      compatibleVehicles: compatibleVehicles ?? this.compatibleVehicles,
      rackId: rackId ?? this.rackId,
      shelfNumber: shelfNumber ?? this.shelfNumber,
      boxNumber: boxNumber ?? this.boxNumber,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
      keywords: keywords ?? this.keywords,
    );
  }
}
