class RateSnapshot {
  final double bcvUsd;
  final double bcvEur;
  final double usdtP2p;
  final double manualRate;
  final DateTime updatedAt;
  final String sourceLabel;

  const RateSnapshot({
    required this.bcvUsd,
    required this.bcvEur,
    required this.usdtP2p,
    required this.manualRate,
    required this.updatedAt,
    required this.sourceLabel,
  });

  /// Percentage gap between USDT P2P and official BCV USD.
  double get gapPercent {
    if (bcvUsd <= 0) return 0;
    return ((usdtP2p - bcvUsd) / bcvUsd) * 100;
  }

  /// EUR to USD cross ratio from official BCV rates.
  double get eurToUsdRatio {
    if (bcvUsd <= 0) return 1.07;
    return bcvEur / bcvUsd;
  }

  RateSnapshot copyWith({
    double? bcvUsd,
    double? bcvEur,
    double? usdtP2p,
    double? manualRate,
    DateTime? updatedAt,
    String? sourceLabel,
  }) {
    return RateSnapshot(
      bcvUsd: bcvUsd ?? this.bcvUsd,
      bcvEur: bcvEur ?? this.bcvEur,
      usdtP2p: usdtP2p ?? this.usdtP2p,
      manualRate: manualRate ?? this.manualRate,
      updatedAt: updatedAt ?? this.updatedAt,
      sourceLabel: sourceLabel ?? this.sourceLabel,
    );
  }

  Map<String, dynamic> toJson() => {
        'bcvUsd': bcvUsd,
        'bcvEur': bcvEur,
        'usdtP2p': usdtP2p,
        'manualRate': manualRate,
        'updatedAt': updatedAt.toIso8601String(),
        'sourceLabel': sourceLabel,
      };

  factory RateSnapshot.fromJson(Map<String, dynamic> json) => RateSnapshot(
        bcvUsd: (json['bcvUsd'] as num).toDouble(),
        bcvEur: (json['bcvEur'] as num).toDouble(),
        usdtP2p: (json['usdtP2p'] as num).toDouble(),
        manualRate: (json['manualRate'] as num).toDouble(),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        sourceLabel: (json['sourceLabel'] as String?) ?? 'local',
      );
}

class RateHistoryPoint {
  final String date; // YYYY-MM-DD
  final double bcvUsd;
  final double bcvEur;
  final double usdtP2p;

  const RateHistoryPoint({
    required this.date,
    required this.bcvUsd,
    required this.bcvEur,
    required this.usdtP2p,
  });

  Map<String, dynamic> toJson() => {
        'date': date,
        'bcvUsd': bcvUsd,
        'bcvEur': bcvEur,
        'usdtP2p': usdtP2p,
      };

  factory RateHistoryPoint.fromJson(Map<String, dynamic> json) =>
      RateHistoryPoint(
        date: json['date'] as String,
        bcvUsd: (json['bcvUsd'] as num).toDouble(),
        bcvEur: (json['bcvEur'] as num? ?? json['bcvUsd'] as num).toDouble(),
        usdtP2p: (json['usdtP2p'] as num? ?? json['bcvUsd'] as num).toDouble(),
      );
}
