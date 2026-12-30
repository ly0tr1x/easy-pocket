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
