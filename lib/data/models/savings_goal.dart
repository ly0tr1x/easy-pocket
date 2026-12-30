import 'enums.dart';

class SavingsGoal {
  final String id;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final CurrencyCode currency;
  final DateTime targetDate;
  final int colorValue;
  final String iconKey;

  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.currency,
    required this.targetDate,
    required this.colorValue,
    this.iconKey = 'wallet',
  });

  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);

  double get remaining => (targetAmount - savedAmount).clamp(0.0, double.infinity);

  double suggestedBiweeklyContribution(DateTime now) {
    final days = targetDate.difference(now).inDays;
    if (days <= 0) return remaining;
    final biweeks = (days / 15).ceil().clamp(1, 999);
    return remaining / biweeks;
  }

  SavingsGoal copyWith({
    String? id,
    String? name,
    double? targetAmount,
    double? savedAmount,
    CurrencyCode? currency,
    DateTime? targetDate,
    int? colorValue,
    String? iconKey,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      currency: currency ?? this.currency,
      targetDate: targetDate ?? this.targetDate,
      colorValue: colorValue ?? this.colorValue,
      iconKey: iconKey ?? this.iconKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'targetAmount': targetAmount,
        'savedAmount': savedAmount,
        'currency': currency.name,
        'targetDate': targetDate.toIso8601String(),
        'colorValue': colorValue,
        'iconKey': iconKey,
      };

  factory SavingsGoal.fromJson(Map<String, dynamic> json) => SavingsGoal(
        id: json['id'] as String,
        name: json['name'] as String,
        targetAmount: (json['targetAmount'] as num).toDouble(),
        savedAmount: (json['savedAmount'] as num).toDouble(),
        currency: CurrencyCode.fromString(json['currency'] as String),
        targetDate: DateTime.parse(json['targetDate'] as String),
        colorValue: json['colorValue'] as int,
        iconKey: (json['iconKey'] as String?) ?? 'wallet',
      );
}
