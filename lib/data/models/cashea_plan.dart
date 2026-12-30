import 'enums.dart';

class CasheaInstallment {
  final int number; // 0 = Inicial, 1..N = Cuotas
  final DateTime dueDate;
  final double amountUsd;
  final bool paid;
  final DateTime? paidAt;
  final double? paidRateUsed;

  const CasheaInstallment({
    required this.number,
    required this.dueDate,
    required this.amountUsd,
    this.paid = false,
    this.paidAt,
    this.paidRateUsed,
  });

  String get label => number == 0 ? 'Inicial' : 'Cuota $number';

  CasheaInstallment copyWith({
    int? number,
    DateTime? dueDate,
    double? amountUsd,
    bool? paid,
    DateTime? paidAt,
    double? paidRateUsed,
  }) {
    return CasheaInstallment(
      number: number ?? this.number,
      dueDate: dueDate ?? this.dueDate,
      amountUsd: amountUsd ?? this.amountUsd,
      paid: paid ?? this.paid,
      paidAt: paidAt ?? this.paidAt,
      paidRateUsed: paidRateUsed ?? this.paidRateUsed,
    );
  }

  Map<String, dynamic> toJson() => {
        'number': number,
        'dueDate': dueDate.toIso8601String(),
        'amountUsd': amountUsd,
        'paid': paid,
        'paidAt': paidAt?.toIso8601String(),
        'paidRateUsed': paidRateUsed,
      };

  factory CasheaInstallment.fromJson(Map<String, dynamic> json) =>
      CasheaInstallment(
        number: json['number'] as int,
        dueDate: DateTime.parse(json['dueDate'] as String),
        amountUsd: (json['amountUsd'] as num).toDouble(),
        paid: (json['paid'] as bool?) ?? false,
        paidAt: json['paidAt'] != null
            ? DateTime.parse(json['paidAt'] as String)
            : null,
        paidRateUsed: (json['paidRateUsed'] as num?)?.toDouble(),
      );
}

class CasheaPlan {
  final String id;
  final String merchant;
  final double totalUsd;
  final double initialPercent; // e.g., 40, 50, 60
  final int installmentCount; // Usually 3
  final int intervalDays; // Cashea default = 14 days
  final DateTime purchaseDate;
  final RateSource rateSource;
  final String platform; // 'cashea' | 'krece' | 'ubii'
  final List<CasheaInstallment> installments;

  const CasheaPlan({
    required this.id,
    required this.merchant,
    required this.totalUsd,
    required this.initialPercent,
    required this.installmentCount,
    this.intervalDays = 14,
    required this.purchaseDate,
    this.rateSource = RateSource.bcvUsd,
    this.platform = 'cashea',
    required this.installments,
  });

  String get platformLabel => switch (platform) {
        'krece' => 'Krece',
        'ubii' => 'Ubii',
        _ => 'Cashea',
      };

  double get remainingUsd => installments
      .where((i) => !i.paid)
      .fold<double>(0, (acc, i) => acc + i.amountUsd);

  double get paidUsd => installments
      .where((i) => i.paid)
      .fold<double>(0, (acc, i) => acc + i.amountUsd);

  bool get isCompleted => installments.every((i) => i.paid);

  CasheaInstallment? get nextDue {
    final pending = installments.where((i) => !i.paid).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return pending.isEmpty ? null : pending.first;
  }

  static List<CasheaInstallment> generateSchedule({
    required double totalUsd,
    required double initialPercent,
    required int installmentCount,
    required int intervalDays,
    required DateTime purchaseDate,
    bool initialPaid = true,
  }) {
    final initialAmount =
        double.parse((totalUsd * (initialPercent / 100)).toStringAsFixed(2));
    final financed = (totalUsd - initialAmount).clamp(0.0, double.infinity);
    final perInstallment = installmentCount > 0
        ? double.parse((financed / installmentCount).toStringAsFixed(2))
        : 0.0;

    final list = <CasheaInstallment>[
      CasheaInstallment(
        number: 0,
        dueDate: purchaseDate,
        amountUsd: initialAmount,
        paid: initialPaid,
        paidAt: initialPaid ? purchaseDate : null,
      ),
    ];

    double running = initialAmount;
    for (var i = 1; i <= installmentCount; i++) {
      final isLast = i == installmentCount;
      final amt = isLast
          ? double.parse((totalUsd - running).toStringAsFixed(2))
          : perInstallment;
      running += amt;
      list.add(
        CasheaInstallment(
          number: i,
          dueDate: purchaseDate.add(Duration(days: intervalDays * i)),
          amountUsd: amt,
        ),
      );
    }
    return list;
  }

  CasheaPlan copyWith({
    String? id,
    String? merchant,
    double? totalUsd,
    double? initialPercent,
    int? installmentCount,
    int? intervalDays,
    DateTime? purchaseDate,
    RateSource? rateSource,
    String? platform,
    List<CasheaInstallment>? installments,
  }) {
    return CasheaPlan(
      id: id ?? this.id,
      merchant: merchant ?? this.merchant,
      totalUsd: totalUsd ?? this.totalUsd,
      initialPercent: initialPercent ?? this.initialPercent,
      installmentCount: installmentCount ?? this.installmentCount,
      intervalDays: intervalDays ?? this.intervalDays,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      rateSource: rateSource ?? this.rateSource,
      platform: platform ?? this.platform,
      installments: installments ?? this.installments,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'merchant': merchant,
        'totalUsd': totalUsd,
        'initialPercent': initialPercent,
        'installmentCount': installmentCount,
        'intervalDays': intervalDays,
        'purchaseDate': purchaseDate.toIso8601String(),
        'rateSource': rateSource.name,
        'platform': platform,
        'installments': installments.map((e) => e.toJson()).toList(),
      };

  factory CasheaPlan.fromJson(Map<String, dynamic> json) => CasheaPlan(
        id: json['id'] as String,
        merchant: json['merchant'] as String,
        totalUsd: (json['totalUsd'] as num).toDouble(),
        initialPercent: (json['initialPercent'] as num).toDouble(),
        installmentCount: json['installmentCount'] as int,
        intervalDays: (json['intervalDays'] as int?) ?? 14,
        purchaseDate: DateTime.parse(json['purchaseDate'] as String),
        rateSource: RateSource.fromString(
          (json['rateSource'] as String?) ?? 'bcvUsd',
        ),
        platform: (json['platform'] as String?) ?? 'cashea',
        installments: (json['installments'] as List<dynamic>)
            .map((e) => CasheaInstallment.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
