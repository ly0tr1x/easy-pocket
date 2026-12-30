import 'enums.dart';

class Account {
  final String id;
  final String name;
  final String subtitle;
  final AccountType type;
  final CurrencyCode currency;
  final double balance;
  final int colorValue;
  final String iconKey;
  final bool includeInTotal;

  const Account({
    required this.id,
    required this.name,
    this.subtitle = '',
    required this.type,
    required this.currency,
    required this.balance,
    required this.colorValue,
    required this.iconKey,
    this.includeInTotal = true,
  });

  Account copyWith({
    String? id,
    String? name,
    String? subtitle,
    AccountType? type,
    CurrencyCode? currency,
    double? balance,
    int? colorValue,
    String? iconKey,
    bool? includeInTotal,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      type: type ?? this.type,
      currency: currency ?? this.currency,
      balance: balance ?? this.balance,
      colorValue: colorValue ?? this.colorValue,
      iconKey: iconKey ?? this.iconKey,
      includeInTotal: includeInTotal ?? this.includeInTotal,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subtitle': subtitle,
        'type': type.name,
        'currency': currency.name,
        'balance': balance,
        'colorValue': colorValue,
        'iconKey': iconKey,
        'includeInTotal': includeInTotal,
      };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
        id: json['id'] as String,
        name: json['name'] as String,
        subtitle: (json['subtitle'] as String?) ?? '',
        type: AccountType.fromString(json['type'] as String),
        currency: CurrencyCode.fromString(json['currency'] as String),
        balance: (json['balance'] as num).toDouble(),
        colorValue: json['colorValue'] as int,
        iconKey: (json['iconKey'] as String?) ?? 'wallet',
        includeInTotal: (json['includeInTotal'] as bool?) ?? true,
      );
}
