class RackBox {
  final String boxId; // e.g. "BOX-A01"
  final String name; // e.g. "Spark Plugs & Sensors"
  final int shelfNumber;
  final String qrCodeData; // e.g. "SPAREDOC://RACK-A/BOX-A01"

  RackBox({
    required this.boxId,
    required this.name,
    required this.shelfNumber,
    required this.qrCodeData,
  });

  Map<String, dynamic> toJson() => {
        'boxId': boxId,
        'name': name,
        'shelfNumber': shelfNumber,
        'qrCodeData': qrCodeData,
      };

  factory RackBox.fromJson(Map<String, dynamic> json) => RackBox(
        boxId: json['boxId'] as String,
        name: json['name'] as String,
        shelfNumber: json['shelfNumber'] as int,
        qrCodeData: json['qrCodeData'] as String,
      );
}

class RackLocation {
  final String rackId; // e.g. "RACK-A"
  final String name; // e.g. "Rack A - Engine & Transmission"
  final String colorHex;
  final int shelfCount;
  final List<RackBox> boxes;

  RackLocation({
    required this.rackId,
    required this.name,
    this.colorHex = '#2563EB',
    this.shelfCount = 3,
    required this.boxes,
  });

  Map<String, dynamic> toJson() => {
        'rackId': rackId,
        'name': name,
        'colorHex': colorHex,
        'shelfCount': shelfCount,
        'boxes': boxes.map((b) => b.toJson()).toList(),
      };

  factory RackLocation.fromJson(Map<String, dynamic> json) => RackLocation(
        rackId: json['rackId'] as String,
        name: json['name'] as String,
        colorHex: json['colorHex'] as String? ?? '#2563EB',
        shelfCount: json['shelfCount'] as int? ?? 3,
        boxes: (json['boxes'] as List<dynamic>? ?? [])
            .map((b) => RackBox.fromJson(b as Map<String, dynamic>))
            .toList(),
      );
}
