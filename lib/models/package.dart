enum PackageSize { small, medium, large, extraLarge }

class Package {
  final String id;
  final PackageSize size;
  final double weight;
  final String description;
  final bool isFragile;
  final String? specialInstructions;

  Package({
    required this.id,
    required this.size,
    required this.weight,
    required this.description,
    this.isFragile = false,
    this.specialInstructions,
  });

  String get sizeLabel {
    switch (size) {
      case PackageSize.small:
        return 'Small (< 5kg)';
      case PackageSize.medium:
        return 'Medium (5-15kg)';
      case PackageSize.large:
        return 'Large (15-30kg)';
      case PackageSize.extraLarge:
        return 'Extra Large (30kg+)';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'size': size.index,
    'weight': weight,
    'description': description,
    'isFragile': isFragile,
    'specialInstructions': specialInstructions,
  };

  factory Package.fromJson(Map<String, dynamic> json) {
    // Support both model-shaped payloads and DB rows (snake_case)
    double _toDouble(dynamic v, {double fallback = 0.0}) {
      if (v is num) return v.toDouble();
      if (v is String) {
        final parsed = double.tryParse(v);
        if (parsed != null) return parsed;
      }
      return fallback;
    }

    final sizeIndex = json['size'] ?? 0;
    final weight = _toDouble(json['weight']);
    final description = json['description'] ?? '';
    final isFragile = json['isFragile'] ?? json['is_fragile'] ?? false;
    final specialInstructions = json['specialInstructions'] ?? json['special_instructions'];

    return Package(
      id: json['id'] ?? '',
      size: PackageSize.values[sizeIndex is int ? sizeIndex : 0],
      weight: weight,
      description: description,
      isFragile: isFragile,
      specialInstructions: specialInstructions,
    );
  }
}