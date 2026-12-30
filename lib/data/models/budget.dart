import 'enums.dart';

class Budget {
  final String id;
  final String name;
  final String? categoryId; // null = total budget
  final double limitAmount;
  final CurrencyCode currency;
  final BudgetPeriod period;
  final RateSource rateSource;

  const Budget({
    required this.id,
    required this.name,
    this.categoryId,
    required this.limitAmount,
    required this.currency,
    required this.period,
    this.rateSource = RateSource.bcvUsd,
  });

  Budget copyWith({
    String? id,
    String? name,
    String? categoryId,
    double? limitAmount,
    CurrencyCode? currency,
    BudgetPeriod? period,
    RateSource? rateSource,
  }) {
    return Budget(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      limitAmount: limitAmount ?? this.limitAmount,
      currency: currency ?? this.currency,
      period: period ?? this.period,
      rateSource: rateSource ?? this.rateSource,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'categoryId': categoryId,
        'limitAmount': limitAmount,
        'currency': currency.name,
        'period': period.name,
        'rateSource': rateSource.name,
      };

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
        id: json['id'] as String,
        name: json['name'] as String,
        categoryId: json['categoryId'] as String?,
        limitAmount: (json['limitAmount'] as num).toDouble(),
        currency: CurrencyCode.fromString(json['currency'] as String),
        period: BudgetPeriod.fromString(json['period'] as String),
        rateSource: RateSource.fromString(
          (json['rateSource'] as String?) ?? 'bcvUsd',
        ),
      );
}
