import 'enums.dart';

class SharedExpenseEntry {
  final String id;
  final String title;
  final double amount;
  final CurrencyCode currency;
  final String paidBy;
  final List<String> participants;
  final DateTime date;

  const SharedExpenseEntry({
    required this.id,
    required this.title,
    required this.amount,
    required this.currency,
    required this.paidBy,
    required this.participants,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'currency': currency.name,
        'paidBy': paidBy,
        'participants': participants,
        'date': date.toIso8601String(),
      };

  factory SharedExpenseEntry.fromJson(Map<String, dynamic> json) =>
      SharedExpenseEntry(
        id: json['id'] as String,
        title: json['title'] as String,
        amount: (json['amount'] as num).toDouble(),
        currency: CurrencyCode.fromString(json['currency'] as String),
        paidBy: json['paidBy'] as String,
        participants: (json['participants'] as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        date: DateTime.parse(json['date'] as String),
      );
}

class SettlementTransfer {
  final String from;
  final String to;
  final double amountUsd;

  const SettlementTransfer({
    required this.from,
    required this.to,
    required this.amountUsd,
  });
}

class SharedGroup {
  final String id;
  final String name;
  final List<String> members;
  final List<SharedExpenseEntry> expenses;

  const SharedGroup({
    required this.id,
    required this.name,
    required this.members,
    this.expenses = const [],
  });

  /// Compute simplified settlement transfers in USD using the caller's converter.
  List<SettlementTransfer> computeSettlements(
    double Function(double amount, CurrencyCode currency) toUsd,
  ) {
    final balances = <String, double>{for (final m in members) m: 0.0};
    for (final e in expenses) {
      if (e.participants.isEmpty) continue;
      final usd = toUsd(e.amount, e.currency);
      final share = usd / e.participants.length;
      balances[e.paidBy] = (balances[e.paidBy] ?? 0) + usd;
      for (final p in e.participants) {
        balances[p] = (balances[p] ?? 0) - share;
      }
    }

    final debtors = <MapEntry<String, double>>[];
    final creditors = <MapEntry<String, double>>[];
    balances.forEach((person, bal) {
      if (bal < -0.01) {
        debtors.add(MapEntry(person, -bal));
      } else if (bal > 0.01) {
        creditors.add(MapEntry(person, bal));
      }
    });

    debtors.sort((a, b) => b.value.compareTo(a.value));
    creditors.sort((a, b) => b.value.compareTo(a.value));

    final result = <SettlementTransfer>[];
    var i = 0;
    var j = 0;
    while (i < debtors.length && j < creditors.length) {
      final d = debtors[i];
      final c = creditors[j];
      final settled = d.value < c.value ? d.value : c.value;
      if (settled > 0.01) {
        result.add(SettlementTransfer(
          from: d.key,
          to: c.key,
          amountUsd: double.parse(settled.toStringAsFixed(2)),
        ));
      }
      debtors[i] = MapEntry(d.key, d.value - settled);
      creditors[j] = MapEntry(c.key, c.value - settled);
      if (debtors[i].value <= 0.01) i++;
      if (creditors[j].value <= 0.01) j++;
    }
    return result;
  }

  SharedGroup copyWith({
    String? id,
    String? name,
    List<String>? members,
    List<SharedExpenseEntry>? expenses,
  }) {
    return SharedGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      members: members ?? this.members,
      expenses: expenses ?? this.expenses,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'members': members,
        'expenses': expenses.map((e) => e.toJson()).toList(),
      };

  factory SharedGroup.fromJson(Map<String, dynamic> json) => SharedGroup(
        id: json['id'] as String,
        name: json['name'] as String,
        members: (json['members'] as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        expenses: (json['expenses'] as List<dynamic>?)
                ?.map((e) =>
                    SharedExpenseEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );
}
