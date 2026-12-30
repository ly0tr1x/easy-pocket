import 'package:easy_pocket/core/services/backup_service.dart';
import 'package:easy_pocket/core/services/security_service.dart';
import 'package:easy_pocket/core/utils/currency_math.dart';
import 'package:easy_pocket/core/utils/formatters.dart';
import 'package:easy_pocket/core/utils/smart_categorizer.dart';
import 'package:easy_pocket/data/database/seed_data.dart';
import 'package:easy_pocket/data/models/cashea_plan.dart';
import 'package:easy_pocket/data/models/enums.dart';
import 'package:easy_pocket/data/models/exchange_rate.dart';
import 'package:easy_pocket/data/models/shared_expense.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleRates = RateSnapshot(
    bcvUsd: 100.0,
    bcvEur: 110.0,
    usdtP2p: 120.0,
    manualRate: 105.0,
    updatedAt: DateTime(2026, 12, 30),
    sourceLabel: 'test',
  );

  test('arithmetic expression evaluator handles decimals and precedence', () {
    expect(Formatters.evalExpression('120 + 45'), 165.0);
    expect(Formatters.evalExpression('10,50 × 2 + 4'), 25.0);
    expect(Formatters.evalExpression('(100 - 20) ÷ 4'), 20.0);
    expect(Formatters.evalExpression('10 / 0'), isNull);
  });

  test('currency math converts VES, USD, USDT, EUR and calculates gap & IGTF', () {
    expect(
      CurrencyMath.convert(100, CurrencyCode.usd, CurrencyCode.ves, sampleRates),
      10000.0,
    );
    expect(
      CurrencyMath.convert(12000, CurrencyCode.ves, CurrencyCode.usdt, sampleRates),
      100.0,
    );
    expect(sampleRates.gapPercent, closeTo(20.0, 0.001));
    expect(CurrencyMath.igtfFor(100, CurrencyCode.usd, true), 3.0);
    expect(CurrencyMath.igtfFor(1000, CurrencyCode.ves, true), 0.0);
  });

  test('devaluation loss calculates purchasing power drop in USD', () {
    final loss = CurrencyMath.vesLossUsd(
      vesBalance: 10000,
      oldRate: 100,
      newRate: 125,
    );
    expect(loss, closeTo(20.0, 0.001));
  });

  test('biweekly budget period splits at the 15th', () {
    final firstHalf = CurrencyMath.periodWindow(
      BudgetPeriod.biweekly,
      DateTime(2026, 12, 10),
    );
    expect(firstHalf.start.day, 1);
    expect(firstHalf.end.day, 15);

    final secondHalf = CurrencyMath.periodWindow(
      BudgetPeriod.biweekly,
      DateTime(2026, 12, 20),
    );
    expect(secondHalf.start.day, 16);
    expect(secondHalf.end.day, 31);
  });

  test('Cashea schedule creates exact 14-day installments summing to total', () {
    final purchase = DateTime(2026, 12, 1);
    final schedule = CasheaPlan.generateSchedule(
      totalUsd: 100,
      initialPercent: 40,
      installmentCount: 3,
      intervalDays: 14,
      purchaseDate: purchase,
    );
    expect(schedule.length, 4);
    expect(schedule[0].amountUsd, 40.0);
    expect(schedule[0].paid, isTrue);
    expect(schedule[1].dueDate, DateTime(2026, 12, 15));
    expect(schedule[2].dueDate, DateTime(2026, 12, 29));
    expect(schedule[3].dueDate, DateTime(2027, 1, 12));
    final sum = schedule.fold<double>(0, (a, i) => a + i.amountUsd);
    expect(sum, closeTo(100.0, 0.01));
  });

  test('SharedGroup computes simplified settlement transfers', () {
    final group = SharedGroup(
      id: 'g1',
      name: 'Casa',
      members: const ['Ana', 'Luis'],
      expenses: [
        SharedExpenseEntry(
          id: 'e1',
          title: 'Mercado',
          amount: 100,
          currency: CurrencyCode.usd,
          paidBy: 'Ana',
          participants: const ['Ana', 'Luis'],
          date: DateTime(2026, 12, 1),
        ),
      ],
    );
    final settlements = group.computeSettlements((amt, _) => amt);
    expect(settlements.length, 1);
    expect(settlements.first.from, 'Luis');
    expect(settlements.first.to, 'Ana');
    expect(settlements.first.amountUsd, 50.0);
  });

  test('AES-256 backup encryption round-trips and rejects wrong passphrase', () {
    const secret = 'mi-clave-segura';
    const payload = '{"hello":"venezuela"}';
    final encrypted = SecurityService.encryptWithPassphrase(payload, secret);
    expect(SecurityService.decryptWithPassphrase(encrypted, secret), payload);
    expect(
      () => SecurityService.decryptWithPassphrase(encrypted, 'otra-clave'),
      throwsA(isA<FormatException>()),
    );
  });

  test('CSV export and import round-trips transactions', () {
    final data = SeedData.createInitial();
    const rawCsv = 'Fecha,Tipo,Título,Monto,Moneda,Tasa\n'
        '2026-12-20T12:00:00,Gasto,Farmatodo,15.50,USD,950.05\n'
        '2026-12-21T09:00:00,Ingreso,Freelance,120.00,USDT,1106.59\n';
    final parsed = BackupService.parseCsvTransactions(
      rawCsv: rawCsv,
      fallbackAccountId: data.accounts.first.id,
      fallbackCategoryId: 'cat_market',
      fallbackRate: data.rates.bcvUsd,
    );
    expect(parsed.length, 2);
    expect(parsed[0].type, TxType.expense);
    expect(parsed[0].amount, 15.50);
    expect(parsed[1].type, TxType.income);
    expect(parsed[1].currency, CurrencyCode.usdt);
  });

  test('SmartCategorizer suggests categories from merchants, rules, and history', () {
    final data = SeedData.createInitial();
    expect(
      SmartCategorizer.suggestCategory(
        text: 'Farmatodo vitaminas',
        type: TxType.expense,
        categories: data.categories,
        history: data.transactions,
      ),
      'cat_health',
    );
    expect(
      SmartCategorizer.suggestCategory(
        text: 'gasolina',
        type: TxType.expense,
        categories: data.categories,
        history: data.transactions,
      ),
      'cat_transport',
    );
    expect(
      SmartCategorizer.suggestCategory(
        text: 'pago cliente diseño',
        type: TxType.income,
        categories: data.categories,
        history: data.transactions,
      ),
      'cat_freelance',
    );
  });

  test('AppData migrates legacy single shoppingList into shoppingLists and preserves autoRecord', () {
    final initial = SeedData.createInitial();
    final json = initial.toJson();
    json.remove('shoppingLists');
    final restored = AppData.fromJson(json);
    expect(restored.shoppingLists.length, 1);
    expect(restored.shoppingLists.first.items.length, initial.shoppingList.length);
    expect(restored.recurring.any((r) => r.autoRecord), isTrue);
  });
}
