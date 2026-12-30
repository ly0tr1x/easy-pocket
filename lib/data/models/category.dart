class FinanceCategory {
  final String id;
  final String name;
  final String iconKey;
  final int colorValue;
  final bool isIncome;

  const FinanceCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    this.isIncome = false,
  });

  FinanceCategory copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? colorValue,
    bool? isIncome,
  }) =>
      FinanceCategory(
        id: id ?? this.id,
        name: name ?? this.name,
        iconKey: iconKey ?? this.iconKey,
        colorValue: colorValue ?? this.colorValue,
        isIncome: isIncome ?? this.isIncome,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'isIncome': isIncome,
      };

  factory FinanceCategory.fromJson(Map<String, dynamic> json) =>
      FinanceCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        iconKey: (json['iconKey'] as String?) ?? 'category',
        colorValue: json['colorValue'] as int,
        isIncome: (json['isIncome'] as bool?) ?? false,
      );
}
