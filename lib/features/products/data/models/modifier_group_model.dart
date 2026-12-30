class ModifierModel {
  const ModifierModel({
    required this.id,
    required this.name,
    this.price = 0,
    this.isActive = true,
  });

  factory ModifierModel.fromJson(Map<String, dynamic> json) {
    return ModifierModel(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num?)?.toDouble() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  final String id;
  final String name;
  final double price;
  final bool isActive;
}

class ModifierGroupModel {
  const ModifierGroupModel({
    required this.id,
    required this.name,
    required this.modifiers,
    String? internalName,
    this.minSelections = 0,
    this.maxSelections,
    this.allowRepeat = false,
    this.isActive = true,
    this.productCount = 0,
  }) : internalName = internalName ?? name;

  factory ModifierGroupModel.fromJson(Map<String, dynamic> json) {
    return ModifierGroupModel(
      id: json['id'] as String,
      name: json['name'] as String,
      internalName: json['internalName'] as String?,
      minSelections: json['minSelections'] as int? ?? 0,
      maxSelections: json['maxSelections'] as int?,
      allowRepeat: json['allowRepeat'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
      productCount: json['productCount'] as int? ?? 0,
      modifiers: [
        for (final modifier in json['modifiers'] as List? ?? const [])
          ModifierModel.fromJson(modifier as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final String name;
  final String internalName;
  final int minSelections;
  final int? maxSelections;
  final bool allowRepeat;
  final bool isActive;
  final List<ModifierModel> modifiers;
  final int productCount;

  bool get hasInternalName => internalName != name;
}
