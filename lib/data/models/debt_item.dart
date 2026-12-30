import 'enums.dart';

class DebtPayment {
  final String id;
  final double amount;
  final CurrencyCode currency;
  final DateTime date;
  final double rateUsed;
  final String note;

  const DebtPayment({
    required this.id,
    required this.amount,
    required this.currency,
    required this.date,
    required this.rateUsed,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'currency': currency.name,
        'date': date.toIso8601String(),
        'rateUsed': rateUsed,
        'note': note,
      };

  factory DebtPayment.fromJson(Map<String, dynamic> json) => DebtPayment(
        id: json['id'] as String,
        amount: (json['amount'] as num).toDouble(),
        currency: CurrencyCode.fromString(json['currency'] as String),
        date: DateTime.parse(json['date'] as String),
        rateUsed: (json['rateUsed'] as num).toDouble(),
        note: (json['note'] as String?) ?? '',
      );
}

class DebtItem {
  final String id;
  final DebtKind kind;
  final String person;
  final String description;
  final double totalAmount;
  final CurrencyCode currency;
  final DateTime createdAt;
  final DateTime? dueDate;
  final List<DebtPayment> payments;

  const DebtItem({
    required this.id,
    required this.kind,
    required this.person,
    this.description = '',
    required this.totalAmount,
    required this.currency,
    required this.createdAt,
    this.dueDate,
    this.payments = const [],
  });

  double get paidAmount =>
      payments.fold<double>(0, (acc, p) => acc + p.amount);

  double get remaining => (totalAmount - paidAmount).clamp(0.0, double.infinity);

  bool get isSettled => remaining <= 0.009;

  DebtItem copyWith({
    String? id,
    DebtKind? kind,
    String? person,
    String? description,
    double? totalAmount,
    CurrencyCode? currency,
    DateTime? createdAt,
    DateTime? dueDate,
    List<DebtPayment>? payments,
  }) {
    return DebtItem(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      person: person ?? this.person,
      description: description ?? this.description,
      totalAmount: totalAmount ?? this.totalAmount,
      currency: currency ?? this.currency,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
      payments: payments ?? this.payments,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'person': person,
        'description': description,
        'totalAmount': totalAmount,
        'currency': currency.name,
        'createdAt': createdAt.toIso8601String(),
        'dueDate': dueDate?.toIso8601String(),
        'payments': payments.map((e) => e.toJson()).toList(),
      };

  factory DebtItem.fromJson(Map<String, dynamic> json) => DebtItem(
        id: json['id'] as String,
        kind: DebtKind.fromString(json['kind'] as String),
        person: json['person'] as String,
        description: (json['description'] as String?) ?? '',
        totalAmount: (json['totalAmount'] as num).toDouble(),
        currency: CurrencyCode.fromString(json['currency'] as String),
        createdAt: DateTime.parse(json['createdAt'] as String),
        dueDate: json['dueDate'] != null
            ? DateTime.parse(json['dueDate'] as String)
            : null,
        payments: (json['payments'] as List<dynamic>?)
                ?.map((e) => DebtPayment.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );
}
