class Address {
  final String id;
  final String label;
  final String fullAddress;
  final double latitude;
  final double longitude;
  final String? instructions;
  final bool isSaved;

  Address({
    required this.id,
    required this.label,
    required this.fullAddress,
    required this.latitude,
    required this.longitude,
    this.instructions,
    this.isSaved = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'fullAddress': fullAddress,
    'latitude': latitude,
    'longitude': longitude,
    'instructions': instructions,
    'isSaved': isSaved,
  };

  factory Address.fromJson(Map<String, dynamic> json) => Address(
    id: json['id'] ?? '',
    label: json['label'] ?? '',
    fullAddress: json['fullAddress'] ?? '',
    latitude: (json['latitude'] is num) ? (json['latitude'] as num).toDouble() : 0.0,
    longitude: (json['longitude'] is num) ? (json['longitude'] as num).toDouble() : 0.0,
    instructions: json['instructions'],
    isSaved: json['isSaved'] ?? false,
  );
}