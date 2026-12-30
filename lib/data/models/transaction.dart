import 'enums.dart';

/// Represents a partial payment leg when paying with mixed methods (e.g., USD cash + Pago Móvil Bs.).
class PaymentSplit {
  final String accountId;
  final CurrencyCode currency;
  final double amount;

  const PaymentSplit({
    required this.accountId,
    required this.currency,
    required this.amount,
  });

  Map<String, dynamic> toJson() => {
        'accountId': accountId,
        'currency': currency.name,
        'amount': amount,
      };

  factory PaymentSplit.fromJson(Map<String, dynamic> json) => PaymentSplit(
        accountId: json['accountId'] as String,
        currency: CurrencyCode.fromString(json['currency'] as String),
        amount: (json['amount'] as num).toDouble(),
      );
}

class MoneyTransaction {
  final String id;
  final TxType type;
  final String title;
  final String note;
  final String accountId;
  final String? toAccountId; // Used for transfers / P2P swaps
  final double? receivedAmount; // Destination amount for cross-currency transfer
  final CurrencyCode? receivedCurrency;
  final String categoryId;
  final double amount; // Native amount in [currency]
  final CurrencyCode currency;
  final RateSource rateSource;
  final double rateUsed; // VES per 1 USD (or EUR if EUR) frozen on tx date
  final double feeAmount; // Optional bank/Pago Móvil fee in [currency]
  final double igtfAmount; // Optional 3% IGTF in [currency]
  final DateTime date;
  final String? merchantId;
  final List<PaymentSplit> mixedSplits;

  const MoneyTransaction({
    required this.id,
    required this.type,
    required this.title,
    this.note = '',
    required this.accountId,
    this.toAccountId,
    this.receivedAmount,
    this.receivedCurrency,
    required this.categoryId,
    required this.amount,
    required this.currency,
    required this.rateSource,
    required this.rateUsed,
    this.feeAmount = 0,
    this.igtfAmount = 0,
    required this.date,
    this.merchantId,
    this.mixedSplits = const [],
  });

  /// Total outflow including fee and IGTF in transaction currency.
  double get totalWithExtras => amount + feeAmount + igtfAmount;

  /// Value frozen in USD equivalent using [rateUsed].
  double get historicalUsd {
    if (currency == CurrencyCode.usd || currency == CurrencyCode.usdt) {
      return totalWithExtras;
    }
    if (currency == CurrencyCode.ves) {
      return rateUsed > 0 ? totalWithExtras / rateUsed : 0;
    }
    return totalWithExtras;
  }

  MoneyTransaction copyWith({
    String? id,
    TxType? type,
    String? title,
    String? note,
    String? accountId,
    String? toAccountId,
    double? receivedAmount,
    CurrencyCode? receivedCurrency,
    String? categoryId,
    double? amount,
    CurrencyCode? currency,
    RateSource? rateSource,
    double? rateUsed,
    double? feeAmount,
    double? igtfAmount,
    DateTime? date,
    String? merchantId,
    List<PaymentSplit>? mixedSplits,
  }) {
    return MoneyTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      note: note ?? this.note,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      receivedAmount: receivedAmount ?? this.receivedAmount,
      receivedCurrency: receivedCurrency ?? this.receivedCurrency,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      rateSource: rateSource ?? this.rateSource,
      rateUsed: rateUsed ?? this.rateUsed,
      feeAmount: feeAmount ?? this.feeAmount,
      igtfAmount: igtfAmount ?? this.igtfAmount,
      date: date ?? this.date,
      merchantId: merchantId ?? this.merchantId,
      mixedSplits: mixedSplits ?? this.mixedSplits,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'note': note,
        'accountId': accountId,
        'toAccountId': toAccountId,
        'receivedAmount': receivedAmount,
        'receivedCurrency': receivedCurrency?.name,
        'categoryId': categoryId,
        'amount': amount,
        'currency': currency.name,
        'rateSource': rateSource.name,
        'rateUsed': rateUsed,
        'feeAmount': feeAmount,
        'igtfAmount': igtfAmount,
        'date': date.toIso8601String(),
        'merchantId': merchantId,
        'mixedSplits': mixedSplits.map((e) => e.toJson()).toList(),
      };

  factory MoneyTransaction.fromJson(Map<String, dynamic> json) =>
      MoneyTransaction(
        id: json['id'] as String,
        type: TxType.fromString(json['type'] as String),
        title: json['title'] as String,
        note: (json['note'] as String?) ?? '',
        accountId: json['accountId'] as String,
        toAccountId: json['toAccountId'] as String?,
        receivedAmount: (json['receivedAmount'] as num?)?.toDouble(),
        receivedCurrency: json['receivedCurrency'] != null
            ? CurrencyCode.fromString(json['receivedCurrency'] as String)
            : null,
        categoryId: json['categoryId'] as String,
        amount: (json['amount'] as num).toDouble(),
        currency: CurrencyCode.fromString(json['currency'] as String),
        rateSource: RateSource.fromString(json['rateSource'] as String),
        rateUsed: (json['rateUsed'] as num).toDouble(),
        feeAmount: (json['feeAmount'] as num?)?.toDouble() ?? 0,
        igtfAmount: (json['igtfAmount'] as num?)?.toDouble() ?? 0,
        date: DateTime.parse(json['date'] as String),
        merchantId: json['merchantId'] as String?,
        mixedSplits: (json['mixedSplits'] as List<dynamic>?)
                ?.map((e) => PaymentSplit.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );
}
