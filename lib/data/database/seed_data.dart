import '../models/account.dart';
import '../models/budget.dart';
import '../models/cashea_plan.dart';
import '../models/category.dart';
import '../models/debt_item.dart';
import '../models/enums.dart';
import '../models/exchange_rate.dart';
import '../models/recurring_item.dart';
import '../models/savings_goal.dart';
import '../models/shared_expense.dart';
import '../models/shopping_item.dart';
import '../models/transaction.dart';

class AppData {
  final int schemaVersion;
  final RateSnapshot rates;
  final List<RateHistoryPoint> rateHistory;
  final CurrencyCode displayCurrency;
  final RateSource defaultRateSource;
  final bool hideBalances;
  final bool showAdBanner;
  final bool biometricEnabled;
  final bool pinEnabled;
  final String customRatesUrl;
  final AppThemeMode themeMode;
  final List<Account> accounts;
  final List<FinanceCategory> categories;
  final List<MoneyTransaction> transactions;
  final List<Budget> budgets;
  final List<SavingsGoal> goals;
  final List<RecurringItem> recurring;
  final List<CasheaPlan> casheaPlans;
  final List<DebtItem> debts;
  final List<ShoppingItem> shoppingList;
  final List<SharedGroup> sharedGroups;
  final List<String> calcHistory;

  const AppData({
    this.schemaVersion = 1,
    required this.rates,
    required this.rateHistory,
    this.displayCurrency = CurrencyCode.usd,
    this.defaultRateSource = RateSource.bcvUsd,
    this.hideBalances = false,
    this.showAdBanner = false,
    this.biometricEnabled = false,
    this.pinEnabled = false,
    this.customRatesUrl = '',
    this.themeMode = AppThemeMode.system,
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.budgets,
    required this.goals,
    required this.recurring,
    required this.casheaPlans,
    required this.debts,
    required this.shoppingList,
    required this.sharedGroups,
    this.calcHistory = const [],
  });

  AppData copyWith({
    RateSnapshot? rates,
    List<RateHistoryPoint>? rateHistory,
    CurrencyCode? displayCurrency,
    RateSource? defaultRateSource,
    bool? hideBalances,
    bool? showAdBanner,
    bool? biometricEnabled,
    bool? pinEnabled,
    String? customRatesUrl,
    AppThemeMode? themeMode,
    List<Account>? accounts,
    List<FinanceCategory>? categories,
    List<MoneyTransaction>? transactions,
    List<Budget>? budgets,
    List<SavingsGoal>? goals,
    List<RecurringItem>? recurring,
    List<CasheaPlan>? casheaPlans,
    List<DebtItem>? debts,
    List<ShoppingItem>? shoppingList,
    List<SharedGroup>? sharedGroups,
    List<String>? calcHistory,
  }) {
    return AppData(
      schemaVersion: schemaVersion,
      rates: rates ?? this.rates,
      rateHistory: rateHistory ?? this.rateHistory,
      displayCurrency: displayCurrency ?? this.displayCurrency,
      defaultRateSource: defaultRateSource ?? this.defaultRateSource,
      hideBalances: hideBalances ?? this.hideBalances,
      showAdBanner: showAdBanner ?? this.showAdBanner,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      customRatesUrl: customRatesUrl ?? this.customRatesUrl,
      themeMode: themeMode ?? this.themeMode,
      accounts: accounts ?? this.accounts,
      categories: categories ?? this.categories,
      transactions: transactions ?? this.transactions,
      budgets: budgets ?? this.budgets,
      goals: goals ?? this.goals,
      recurring: recurring ?? this.recurring,
      casheaPlans: casheaPlans ?? this.casheaPlans,
      debts: debts ?? this.debts,
      shoppingList: shoppingList ?? this.shoppingList,
      sharedGroups: sharedGroups ?? this.sharedGroups,
      calcHistory: calcHistory ?? this.calcHistory,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'rates': rates.toJson(),
        'rateHistory': rateHistory.map((e) => e.toJson()).toList(),
        'displayCurrency': displayCurrency.name,
        'defaultRateSource': defaultRateSource.name,
        'hideBalances': hideBalances,
        'showAdBanner': showAdBanner,
        'biometricEnabled': biometricEnabled,
        'pinEnabled': pinEnabled,
        'customRatesUrl': customRatesUrl,
        'themeMode': themeMode.name,
        'accounts': accounts.map((e) => e.toJson()).toList(),
        'categories': categories.map((e) => e.toJson()).toList(),
        'transactions': transactions.map((e) => e.toJson()).toList(),
        'budgets': budgets.map((e) => e.toJson()).toList(),
        'goals': goals.map((e) => e.toJson()).toList(),
        'recurring': recurring.map((e) => e.toJson()).toList(),
        'casheaPlans': casheaPlans.map((e) => e.toJson()).toList(),
        'debts': debts.map((e) => e.toJson()).toList(),
        'shoppingList': shoppingList.map((e) => e.toJson()).toList(),
        'sharedGroups': sharedGroups.map((e) => e.toJson()).toList(),
        'calcHistory': calcHistory,
      };

  factory AppData.fromJson(Map<String, dynamic> json) => AppData(
        schemaVersion: (json['schemaVersion'] as int?) ?? 1,
        rates: RateSnapshot.fromJson(json['rates'] as Map<String, dynamic>),
        rateHistory: (json['rateHistory'] as List<dynamic>? ?? [])
            .map((e) => RateHistoryPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        displayCurrency: CurrencyCode.fromString(
          (json['displayCurrency'] as String?) ?? 'usd',
        ),
        defaultRateSource: RateSource.fromString(
          (json['defaultRateSource'] as String?) ?? 'bcvUsd',
        ),
        hideBalances: (json['hideBalances'] as bool?) ?? false,
        showAdBanner: (json['showAdBanner'] as bool?) ?? false,
        biometricEnabled: (json['biometricEnabled'] as bool?) ?? false,
        pinEnabled: (json['pinEnabled'] as bool?) ?? false,
        customRatesUrl: (json['customRatesUrl'] as String?) ?? '',
        themeMode: AppThemeMode.fromString(
          (json['themeMode'] as String?) ?? 'system',
        ),
        accounts: (json['accounts'] as List<dynamic>? ?? [])
            .map((e) => Account.fromJson(e as Map<String, dynamic>))
            .toList(),
        categories: (json['categories'] as List<dynamic>? ?? [])
            .map((e) => FinanceCategory.fromJson(e as Map<String, dynamic>))
            .toList(),
        transactions: (json['transactions'] as List<dynamic>? ?? [])
            .map((e) => MoneyTransaction.fromJson(e as Map<String, dynamic>))
            .toList(),
        budgets: (json['budgets'] as List<dynamic>? ?? [])
            .map((e) => Budget.fromJson(e as Map<String, dynamic>))
            .toList(),
        goals: (json['goals'] as List<dynamic>? ?? [])
            .map((e) => SavingsGoal.fromJson(e as Map<String, dynamic>))
            .toList(),
        recurring: (json['recurring'] as List<dynamic>? ?? [])
            .map((e) => RecurringItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        casheaPlans: (json['casheaPlans'] as List<dynamic>? ?? [])
            .map((e) => CasheaPlan.fromJson(e as Map<String, dynamic>))
            .toList(),
        debts: (json['debts'] as List<dynamic>? ?? [])
            .map((e) => DebtItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        shoppingList: (json['shoppingList'] as List<dynamic>? ?? [])
            .map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        sharedGroups: (json['sharedGroups'] as List<dynamic>? ?? [])
            .map((e) => SharedGroup.fromJson(e as Map<String, dynamic>))
            .toList(),
        calcHistory: (json['calcHistory'] as List<dynamic>? ?? [])
            .map((e) => e as String)
            .toList(),
      );
}

class SeedData {
  static List<FinanceCategory> defaultCategories() => const [
        FinanceCategory(
          id: 'cat_market',
          name: 'Mercado',
          iconKey: 'market',
          colorValue: 0xFF16A34A,
        ),
        FinanceCategory(
          id: 'cat_food',
          name: 'Comida',
          iconKey: 'food',
          colorValue: 0xFFEA580C,
        ),
        FinanceCategory(
          id: 'cat_transport',
          name: 'Transporte',
          iconKey: 'transport',
          colorValue: 0xFF2563EB,
        ),
        FinanceCategory(
          id: 'cat_health',
          name: 'Salud',
          iconKey: 'health',
          colorValue: 0xFFDC2626,
        ),
        FinanceCategory(
          id: 'cat_home',
          name: 'Hogar',
          iconKey: 'home',
          colorValue: 0xFF7C3AED,
        ),
        FinanceCategory(
          id: 'cat_services',
          name: 'Servicios',
          iconKey: 'services',
          colorValue: 0xFFD97706,
        ),
        FinanceCategory(
          id: 'cat_internet',
          name: 'Internet / Móvil',
          iconKey: 'internet',
          colorValue: 0xFF0891B2,
        ),
        FinanceCategory(
          id: 'cat_cashea',
          name: 'Cuotas Cashea',
          iconKey: 'cashea',
          colorValue: 0xFFCA8A04,
        ),
        FinanceCategory(
          id: 'cat_fun',
          name: 'Salidas / Ocio',
          iconKey: 'fun',
          colorValue: 0xFFDB2777,
        ),
        FinanceCategory(
          id: 'cat_edu',
          name: 'Educación',
          iconKey: 'edu',
          colorValue: 0xFF4F46E5,
        ),
        FinanceCategory(
          id: 'cat_clothes',
          name: 'Ropa',
          iconKey: 'clothes',
          colorValue: 0xFF0D9488,
        ),
        FinanceCategory(
          id: 'cat_transfer',
          name: 'Cambio / P2P',
          iconKey: 'exchange',
          colorValue: 0xFF64748B,
        ),
        FinanceCategory(
          id: 'cat_salary',
          name: 'Sueldo / Quincena',
          iconKey: 'salary',
          colorValue: 0xFF15803D,
          isIncome: true,
        ),
        FinanceCategory(
          id: 'cat_freelance',
          name: 'Freelance',
          iconKey: 'freelance',
          colorValue: 0xFF0F766E,
          isIncome: true,
        ),
        FinanceCategory(
          id: 'cat_remittance',
          name: 'Remesa / Apoyo',
          iconKey: 'remittance',
          colorValue: 0xFF0284C7,
          isIncome: true,
        ),
        FinanceCategory(
          id: 'cat_other_in',
          name: 'Otro ingreso',
          iconKey: 'gift',
          colorValue: 0xFF059669,
          isIncome: true,
        ),
      ];

  /// Clean initial dataset with realistic Venezuelan accounts so first launch feels immediately useful.
  /// All sample rates are clearly tagged as `referencia inicial` until the user syncs live rates.
  static AppData createInitial({DateTime? now}) {
    final t = now ?? DateTime.now();
    // Reference snapshot; user taps "Actualizar" to pull live ve.dolarapi.com rates.
    final rates = RateSnapshot(
      bcvUsd: 950.05,
      bcvEur: 1013.56,
      usdtP2p: 1106.59,
      manualRate: 980.00,
      updatedAt: t,
      sourceLabel: 'referencia inicial (toca actualizar)',
    );

    final history = <RateHistoryPoint>[];
    for (var i = 13; i >= 0; i--) {
      final d = t.subtract(Duration(days: i));
      final label =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final factor = 1 - (i * 0.0065);
      final p2pFactor = 1 - (i * 0.0085);
      history.add(
        RateHistoryPoint(
          date: label,
          bcvUsd: double.parse((rates.bcvUsd * factor).toStringAsFixed(2)),
          bcvEur: double.parse((rates.bcvEur * factor).toStringAsFixed(2)),
          usdtP2p: double.parse((rates.usdtP2p * p2pFactor).toStringAsFixed(2)),
        ),
      );
    }

    final accounts = [
      const Account(
        id: 'acc_banesco',
        name: 'Banesco',
        subtitle: 'Cuenta corriente · Pago Móvil',
        type: AccountType.bank,
        currency: CurrencyCode.ves,
        balance: 0,
        colorValue: 0xFF007934,
        iconKey: 'bank',
      ),
      const Account(
        id: 'acc_cash_usd',
        name: 'Efectivo USD',
        subtitle: 'Dólares físicos',
        type: AccountType.cash,
        currency: CurrencyCode.usd,
        balance: 0,
        colorValue: 0xFF2E7D32,
        iconKey: 'cash',
      ),
      const Account(
        id: 'acc_binance',
        name: 'Binance USDT',
        subtitle: 'Fondos P2P',
        type: AccountType.crypto,
        currency: CurrencyCode.usdt,
        balance: 0,
        colorValue: 0xFFD4A017,
        iconKey: 'crypto',
      ),
      const Account(
        id: 'acc_zinli',
        name: 'Zinli',
        subtitle: 'Billetera digital USD',
        type: AccountType.digitalWallet,
        currency: CurrencyCode.usd,
        balance: 0,
        colorValue: 0xFF6A1B9A,
        iconKey: 'wallet',
      ),
    ];

    final budgets = [
      const Budget(
        id: 'bud_market',
        name: 'Mercado',
        categoryId: 'cat_market',
        limitAmount: 200,
        currency: CurrencyCode.usd,
        period: BudgetPeriod.monthly,
      ),
      const Budget(
        id: 'bud_food',
        name: 'Comida y café',
        categoryId: 'cat_food',
        limitAmount: 60,
        currency: CurrencyCode.usd,
        period: BudgetPeriod.biweekly,
      ),
    ];

    return AppData(
      rates: rates,
      rateHistory: history,
      accounts: accounts,
      categories: defaultCategories(),
      transactions: const [],
      budgets: budgets,
      goals: const [],
      recurring: const [],
      casheaPlans: const [],
      debts: const [],
      shoppingList: const [],
      sharedGroups: const [],
    );
  }
}
