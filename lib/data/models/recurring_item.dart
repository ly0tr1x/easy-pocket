import 'enums.dart';

class RecurringItem {
  final String id;
  final String title;
  final double amount;
  final CurrencyCode currency;
  final String categoryId;
  final String accountId;
  final int intervalDays; // 7 weekly, 14/15 biweekly, 30 monthly
  final DateTime nextDueDate;
  final bool isIncome;
  final bool active;
  final bool autoRecord; // true = scheduled automatic entry on due date; false = manual quick-record

  const RecurringItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.currency,
    required this.categoryId,
    required this.accountId,
    required this.intervalDays,
    required this.nextDueDate,
    this.isIncome = false,
    this.active = true,
    this.autoRecord = false,
  });

  String get cadenceLabel {
    if (intervalDays == 7) return 'Semanal';
    if (intervalDays == 14) return 'Cada 14 días';
    if (intervalDays == 15) return 'Quincenal';
    if (intervalDays == 30) return 'Mensual';
    return 'Cada $intervalDays días';
  }

  RecurringItem copyWith({
    String? id,
    String? title,
    double? amount,
    CurrencyCode? currency,
    String? categoryId,
    String? accountId,
    int? intervalDays,
    DateTime? nextDueDate,
    bool? isIncome,
    bool? active,
    bool? autoRecord,
  }) {
    return RecurringItem(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      intervalDays: intervalDays ?? this.intervalDays,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      isIncome: isIncome ?? this.isIncome,
      active: active ?? this.active,
      autoRecord: autoRecord ?? this.autoRecord,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'currency': currency.name,
        'categoryId': categoryId,
        'accountId': accountId,
        'intervalDays': intervalDays,
        'nextDueDate': nextDueDate.toIso8601String(),
        'isIncome': isIncome,
        'active': active,
        'autoRecord': autoRecord,
      };

  factory RecurringItem.fromJson(Map<String, dynamic> json) => RecurringItem(
        id: json['id'] as String,
        title: json['title'] as String,
        amount: (json['amount'] as num).toDouble(),
        currency: CurrencyCode.fromString(json['currency'] as String),
        categoryId: json['categoryId'] as String,
        accountId: json['accountId'] as String,
        intervalDays: json['intervalDays'] as int,
        nextDueDate: DateTime.parse(json['nextDueDate'] as String),
        isIncome: (json['isIncome'] as bool?) ?? false,
        active: (json['active'] as bool?) ?? true,
        autoRecord: (json['autoRecord'] as bool?) ?? false,
      );
}
