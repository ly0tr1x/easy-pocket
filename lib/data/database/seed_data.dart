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

  // Optional session info (user can continue without an account)
  final String authProvider; // '' | 'google' | 'email' | 'phone' | 'guest'
  final String userLabel;

  // Android notification reader preferences
  final bool notifEnabled;
  final String notifMode; // 'ask' | 'auto'
  final Map<String, bool> notifApps;

  // Smart spending alert preferences
  final bool alertsEnabled;
  final int alertThresholdPct; // 70 | 80 | 90
  final bool alertOnBudget;
  final bool alertOutOfBudget;
  final bool alertOnPace;

  final List<Account> accounts;
  final List<FinanceCategory> categories;
  final List<MoneyTransaction> transactions;
  final List<Budget> budgets;
  final List<SavingsGoal> goals;
  final List<RecurringItem> recurring;
  final List<CasheaPlan> casheaPlans;
  final List<DebtItem> debts;
  final List<ShoppingItem> shoppingList; // legacy mirror of active list
  final List<ShoppingListGroup> shoppingLists;
  final String activeShoppingListId;
  final List<SharedGroup> sharedGroups;
  final List<String> calcHistory;

  const AppData({
    this.schemaVersion = 3,
    required this.rates,
    required this.rateHistory,
    this.displayCurrency = CurrencyCode.usd,
    this.defaultRateSource = RateSource.bcvUsd,
    this.hideBalances = false,
    this.showAdBanner = false,
    this.biometricEnabled = false,
    this.pinEnabled = false,
    this.customRatesUrl = '',
    this.themeMode = AppThemeMode.dark,
    this.authProvider = '',
    this.userLabel = '',
    this.notifEnabled = false,
    this.notifMode = 'ask',
    this.notifApps = const {
      '0134': true,
      '0105': true,
      '0102': true,
      '0108': true,
      '0191': true,
      'binance': true,
      'zinli': true,
      'zelle': true,
      'paypal': true,
    },
    this.alertsEnabled = true,
    this.alertThresholdPct = 80,
    this.alertOnBudget = true,
    this.alertOutOfBudget = true,
    this.alertOnPace = true,
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.budgets,
    required this.goals,
    required this.recurring,
    required this.casheaPlans,
    required this.debts,
    required this.shoppingList,
    this.shoppingLists = const [],
    this.activeShoppingListId = '',
    required this.sharedGroups,
    this.calcHistory = const [],
  });

  ShoppingListGroup? get activeShoppingList {
    if (shoppingLists.isEmpty) return null;
    return shoppingLists.firstWhere(
      (l) => l.id == activeShoppingListId,
      orElse: () => shoppingLists.first,
    );
  }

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
    String? authProvider,
    String? userLabel,
    bool? notifEnabled,
    String? notifMode,
    Map<String, bool>? notifApps,
    bool? alertsEnabled,
    int? alertThresholdPct,
    bool? alertOnBudget,
    bool? alertOutOfBudget,
    bool? alertOnPace,
    List<Account>? accounts,
    List<FinanceCategory>? categories,
    List<MoneyTransaction>? transactions,
    List<Budget>? budgets,
    List<SavingsGoal>? goals,
    List<RecurringItem>? recurring,
    List<CasheaPlan>? casheaPlans,
    List<DebtItem>? debts,
    List<ShoppingItem>? shoppingList,
    List<ShoppingListGroup>? shoppingLists,
    String? activeShoppingListId,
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
      authProvider: authProvider ?? this.authProvider,
      userLabel: userLabel ?? this.userLabel,
      notifEnabled: notifEnabled ?? this.notifEnabled,
      notifMode: notifMode ?? this.notifMode,
      notifApps: notifApps ?? this.notifApps,
      alertsEnabled: alertsEnabled ?? this.alertsEnabled,
      alertThresholdPct: alertThresholdPct ?? this.alertThresholdPct,
      alertOnBudget: alertOnBudget ?? this.alertOnBudget,
      alertOutOfBudget: alertOutOfBudget ?? this.alertOutOfBudget,
      alertOnPace: alertOnPace ?? this.alertOnPace,
      accounts: accounts ?? this.accounts,
      categories: categories ?? this.categories,
      transactions: transactions ?? this.transactions,
      budgets: budgets ?? this.budgets,
      goals: goals ?? this.goals,
      recurring: recurring ?? this.recurring,
      casheaPlans: casheaPlans ?? this.casheaPlans,
      debts: debts ?? this.debts,
      shoppingList: shoppingList ?? this.shoppingList,
      shoppingLists: shoppingLists ?? this.shoppingLists,
      activeShoppingListId: activeShoppingListId ?? this.activeShoppingListId,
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
        'authProvider': authProvider,
        'userLabel': userLabel,
        'notifEnabled': notifEnabled,
        'notifMode': notifMode,
        'notifApps': notifApps,
        'alertsEnabled': alertsEnabled,
        'alertThresholdPct': alertThresholdPct,
        'alertOnBudget': alertOnBudget,
        'alertOutOfBudget': alertOutOfBudget,
        'alertOnPace': alertOnPace,
        'accounts': accounts.map((e) => e.toJson()).toList(),
        'categories': categories.map((e) => e.toJson()).toList(),
        'transactions': transactions.map((e) => e.toJson()).toList(),
        'budgets': budgets.map((e) => e.toJson()).toList(),
        'goals': goals.map((e) => e.toJson()).toList(),
        'recurring': recurring.map((e) => e.toJson()).toList(),
        'casheaPlans': casheaPlans.map((e) => e.toJson()).toList(),
        'debts': debts.map((e) => e.toJson()).toList(),
        'shoppingList': shoppingList.map((e) => e.toJson()).toList(),
        'shoppingLists': shoppingLists.map((e) => e.toJson()).toList(),
        'activeShoppingListId': activeShoppingListId,
        'sharedGroups': sharedGroups.map((e) => e.toJson()).toList(),
        'calcHistory': calcHistory,
      };

  factory AppData.fromJson(Map<String, dynamic> json) {
    final rawNotifApps = json['notifApps'] as Map<String, dynamic>?;
    final legacyItems = (json['shoppingList'] as List<dynamic>? ?? [])
        .map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final parsedLists = (json['shoppingLists'] as List<dynamic>? ?? [])
        .map((e) => ShoppingListGroup.fromJson(e as Map<String, dynamic>))
        .toList();
    final lists = parsedLists.isNotEmpty
        ? parsedLists
        : [
            ShoppingListGroup(
              id: 'list_default',
              name: 'Mercado del mes',
              createdAt: DateTime.now(),
              items: legacyItems,
            ),
          ];
    final activeId = (json['activeShoppingListId'] as String?) ?? '';
    final effectiveActiveId =
        lists.any((l) => l.id == activeId) ? activeId : lists.first.id;
    final activeItems = lists
        .firstWhere((l) => l.id == effectiveActiveId, orElse: () => lists.first)
        .items;

    return AppData(
      schemaVersion: (json['schemaVersion'] as int?) ?? 3,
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
        (json['themeMode'] as String?) ?? 'dark',
      ),
      authProvider: (json['authProvider'] as String?) ?? '',
      userLabel: (json['userLabel'] as String?) ?? '',
      notifEnabled: (json['notifEnabled'] as bool?) ?? false,
      notifMode: (json['notifMode'] as String?) ?? 'ask',
      notifApps: rawNotifApps != null
          ? rawNotifApps.map((k, v) => MapEntry(k, v == true))
          : const {
              '0134': true,
              '0105': true,
              '0102': true,
              '0108': true,
              '0191': true,
              'binance': true,
              'zinli': true,
              'zelle': true,
              'paypal': true,
            },
      alertsEnabled: (json['alertsEnabled'] as bool?) ?? true,
      alertThresholdPct: (json['alertThresholdPct'] as int?) ?? 80,
      alertOnBudget: (json['alertOnBudget'] as bool?) ?? true,
      alertOutOfBudget: (json['alertOutOfBudget'] as bool?) ?? true,
      alertOnPace: (json['alertOnPace'] as bool?) ?? true,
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
      shoppingList: activeItems,
      shoppingLists: lists,
      activeShoppingListId: effectiveActiveId,
      sharedGroups: (json['sharedGroups'] as List<dynamic>? ?? [])
          .map((e) => SharedGroup.fromJson(e as Map<String, dynamic>))
          .toList(),
      calcHistory: (json['calcHistory'] as List<dynamic>? ?? [])
          .map((e) => e as String)
          .toList(),
    );
  }
}

class SeedData {
  static List<FinanceCategory> defaultCategories() => const [
        FinanceCategory(id: 'cat_market', name: 'Mercado', iconKey: 'market', colorValue: 0xFF22C55E),
        FinanceCategory(id: 'cat_food', name: 'Comida', iconKey: 'food', colorValue: 0xFFF97316),
        FinanceCategory(id: 'cat_transport', name: 'Transporte', iconKey: 'transport', colorValue: 0xFF3B82F6),
        FinanceCategory(id: 'cat_health', name: 'Salud', iconKey: 'health', colorValue: 0xFFEF4444),
        FinanceCategory(id: 'cat_home', name: 'Hogar', iconKey: 'home', colorValue: 0xFF8B5CF6),
        FinanceCategory(id: 'cat_services', name: 'Servicios', iconKey: 'services', colorValue: 0xFFEAB308),
        FinanceCategory(id: 'cat_internet', name: 'Internet', iconKey: 'internet', colorValue: 0xFF06B6D4),
        FinanceCategory(id: 'cat_fun', name: 'Salidas', iconKey: 'fun', colorValue: 0xFFEC4899),
        FinanceCategory(id: 'cat_clothes', name: 'Ropa', iconKey: 'clothes', colorValue: 0xFF14B8A6),
        FinanceCategory(id: 'cat_edu', name: 'Educación', iconKey: 'edu', colorValue: 0xFF6366F1),
        FinanceCategory(id: 'cat_cashea', name: 'Cuotas', iconKey: 'cashea', colorValue: 0xFFF59E0B),
        FinanceCategory(id: 'cat_transfer', name: 'P2P / Cambio', iconKey: 'exchange', colorValue: 0xFF64748B),
        FinanceCategory(id: 'cat_salary', name: 'Sueldo', iconKey: 'salary', colorValue: 0xFF22C55E, isIncome: true),
        FinanceCategory(id: 'cat_freelance', name: 'Freelance', iconKey: 'freelance', colorValue: 0xFF14B8A6, isIncome: true),
        FinanceCategory(id: 'cat_remittance', name: 'Remesa', iconKey: 'remittance', colorValue: 0xFF38BDF8, isIncome: true),
        FinanceCategory(id: 'cat_other_in', name: 'Otro ingreso', iconKey: 'gift', colorValue: 0xFF10B981, isIncome: true),
      ];

  /// Rich, realistic initial dataset mirroring the approved Easy Pocket prototype.
  static AppData createInitial({DateTime? now}) {
    final t = now ?? DateTime.now();
    final rates = RateSnapshot(
      bcvUsd: 950.05,
      bcvEur: 1013.56,
      usdtP2p: 1106.59,
      manualRate: 980.00,
      updatedAt: t,
      sourceLabel: 'BCV · referencia',
    );

    final history = <RateHistoryPoint>[];
    for (var i = 13; i >= 0; i--) {
      final d = t.subtract(Duration(days: i));
      final label =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final factor = 1 - (i * 0.0065);
      final p2pFactor = 1 - (i * 0.0085);
      history.add(RateHistoryPoint(
        date: label,
        bcvUsd: double.parse((rates.bcvUsd * factor).toStringAsFixed(2)),
        bcvEur: double.parse((rates.bcvEur * factor).toStringAsFixed(2)),
        usdtP2p: double.parse((rates.usdtP2p * p2pFactor).toStringAsFixed(2)),
      ));
    }

    final accounts = [
      const Account(
        id: 'acc_banesco',
        brandId: '0134',
        name: 'Banesco',
        subtitle: 'Corriente · Pago Móvil',
        type: AccountType.bank,
        currency: CurrencyCode.ves,
        balance: 54620.00,
        colorValue: 0xFF007934,
        iconKey: 'bank',
      ),
      const Account(
        id: 'acc_mercantil',
        brandId: '0105',
        name: 'Mercantil',
        subtitle: 'Ahorro · Pago Móvil',
        type: AccountType.bank,
        currency: CurrencyCode.ves,
        balance: 18500.00,
        colorValue: 0xFF003B71,
        iconKey: 'bank',
      ),
      const Account(
        id: 'acc_binance',
        brandId: 'binance',
        name: 'Binance',
        subtitle: 'USDT · P2P',
        type: AccountType.crypto,
        currency: CurrencyCode.usdt,
        balance: 420.50,
        colorValue: 0xFF181A20,
        iconKey: 'crypto',
      ),
      const Account(
        id: 'acc_zelle',
        brandId: 'zelle',
        name: 'Zelle',
        subtitle: 'Cuenta USD',
        type: AccountType.international,
        currency: CurrencyCode.usd,
        balance: 280.00,
        colorValue: 0xFF6D1ED4,
        iconKey: 'wallet',
      ),
      const Account(
        id: 'acc_zinli',
        brandId: 'zinli',
        name: 'Zinli',
        subtitle: 'Tarjeta prepagada',
        type: AccountType.digitalWallet,
        currency: CurrencyCode.usd,
        balance: 96.88,
        colorValue: 0xFF6B21A8,
        iconKey: 'wallet',
      ),
      const Account(
        id: 'acc_cash_usd',
        brandId: 'cash_usd',
        name: 'Efectivo USD',
        subtitle: 'Dólares físicos',
        type: AccountType.cash,
        currency: CurrencyCode.usd,
        balance: 180.00,
        colorValue: 0xFF166534,
        iconKey: 'cash',
      ),
    ];

    final transactions = [
      MoneyTransaction(
        id: 'tx_1',
        type: TxType.expense,
        title: "Plaza's",
        note: 'Mercado semanal',
        accountId: 'acc_banesco',
        categoryId: 'cat_market',
        merchantId: 'elplazas',
        amount: 40377.12,
        currency: CurrencyCode.ves,
        rateSource: RateSource.bcvUsd,
        rateUsed: rates.bcvUsd,
        date: t.subtract(const Duration(hours: 2)),
      ),
      MoneyTransaction(
        id: 'tx_2',
        type: TxType.expense,
        title: 'Farmatodo',
        note: 'Vitaminas y farmacia',
        accountId: 'acc_zinli',
        categoryId: 'cat_health',
        merchantId: 'farmatodo',
        amount: 15.00,
        currency: CurrencyCode.usd,
        rateSource: RateSource.bcvUsd,
        rateUsed: rates.bcvUsd,
        date: t.subtract(const Duration(days: 1, hours: 3)),
      ),
      MoneyTransaction(
        id: 'tx_3',
        type: TxType.expense,
        title: 'Netflix',
        note: 'Plan estándar',
        accountId: 'acc_zinli',
        categoryId: 'cat_services',
        merchantId: 'netflix',
        amount: 7.99,
        currency: CurrencyCode.usd,
        rateSource: RateSource.bcvUsd,
        rateUsed: rates.bcvUsd,
        date: t.subtract(const Duration(days: 2)),
      ),
      MoneyTransaction(
        id: 'tx_4',
        type: TxType.income,
        title: 'Pago cliente freelance',
        note: 'Diseño web',
        accountId: 'acc_binance',
        categoryId: 'cat_freelance',
        amount: 240.00,
        currency: CurrencyCode.usdt,
        rateSource: RateSource.usdtP2p,
        rateUsed: rates.usdtP2p,
        date: t.subtract(const Duration(days: 3)),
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
        name: 'Comida',
        categoryId: 'cat_food',
        limitAmount: 60,
        currency: CurrencyCode.usd,
        period: BudgetPeriod.biweekly,
      ),
      const Budget(
        id: 'bud_services',
        name: 'Servicios',
        categoryId: 'cat_services',
        limitAmount: 45,
        currency: CurrencyCode.usd,
        period: BudgetPeriod.monthly,
      ),
    ];

    final casheaPlans = [
      CasheaPlan(
        id: 'bnpl_cashea_1',
        platform: 'cashea',
        merchant: 'Traki',
        totalUsd: 120.00,
        initialPercent: 50,
        installmentCount: 3,
        intervalDays: 14,
        purchaseDate: t.subtract(const Duration(days: 10)),
        rateSource: RateSource.bcvUsd,
        installments: CasheaPlan.generateSchedule(
          totalUsd: 120.00,
          initialPercent: 50,
          installmentCount: 3,
          intervalDays: 14,
          purchaseDate: t.subtract(const Duration(days: 10)),
        ),
      ),
      CasheaPlan(
        id: 'bnpl_krece_1',
        platform: 'krece',
        merchant: 'Celular Android',
        totalUsd: 150.00,
        initialPercent: 50,
        installmentCount: 3,
        intervalDays: 14,
        purchaseDate: t.subtract(const Duration(days: 12)),
        rateSource: RateSource.bcvUsd,
        installments: CasheaPlan.generateSchedule(
          totalUsd: 150.00,
          initialPercent: 50,
          installmentCount: 3,
          intervalDays: 14,
          purchaseDate: t.subtract(const Duration(days: 12)),
        ),
      ),
      CasheaPlan(
        id: 'bnpl_ubii_1',
        platform: 'ubii',
        merchant: 'Multimax',
        totalUsd: 80.00,
        initialPercent: 40,
        installmentCount: 3,
        intervalDays: 14,
        purchaseDate: t.subtract(const Duration(days: 5)),
        rateSource: RateSource.bcvUsd,
        installments: CasheaPlan.generateSchedule(
          totalUsd: 80.00,
          initialPercent: 40,
          installmentCount: 3,
          intervalDays: 14,
          purchaseDate: t.subtract(const Duration(days: 5)),
        ),
      ),
    ];

    final goals = [
      SavingsGoal(
        id: 'goal_1',
        name: 'Fondo de emergencia',
        targetAmount: 1000,
        savedAmount: 360,
        currency: CurrencyCode.usd,
        colorValue: 0xFF6D4AFF,
        targetDate: t.add(const Duration(days: 120)),
      ),
      SavingsGoal(
        id: 'goal_2',
        name: 'Cambio de batería',
        targetAmount: 180,
        savedAmount: 95,
        currency: CurrencyCode.usd,
        colorValue: 0xFF22C55E,
        targetDate: t.add(const Duration(days: 45)),
      ),
    ];

    final recurring = [
      RecurringItem(
        id: 'rec_1',
        title: 'Fibex',
        amount: 25.00,
        currency: CurrencyCode.usd,
        accountId: 'acc_banesco',
        categoryId: 'cat_internet',
        intervalDays: 30,
        nextDueDate: t.add(const Duration(days: 6)),
        autoRecord: true,
      ),
      RecurringItem(
        id: 'rec_2',
        title: 'Netflix',
        amount: 7.99,
        currency: CurrencyCode.usd,
        accountId: 'acc_zinli',
        categoryId: 'cat_services',
        intervalDays: 30,
        nextDueDate: t.add(const Duration(days: 28)),
        autoRecord: true,
      ),
      RecurringItem(
        id: 'rec_3',
        title: 'Spotify',
        amount: 5.99,
        currency: CurrencyCode.usd,
        accountId: 'acc_zinli',
        categoryId: 'cat_services',
        intervalDays: 30,
        nextDueDate: t.add(const Duration(days: 14)),
      ),
    ];

    final shopping = [
      const ShoppingItem(id: 'sh_1', name: 'Harina PAN', quantity: 2, unitPrice: 1.35, currency: CurrencyCode.usd),
      const ShoppingItem(id: 'sh_2', name: 'Pollo entero', quantity: 1, unitPrice: 6.50, currency: CurrencyCode.usd),
      const ShoppingItem(id: 'sh_3', name: 'Cartón de huevos', quantity: 1, unitPrice: 4.80, currency: CurrencyCode.usd, checked: true),
    ];

    final shoppingLists = [
      ShoppingListGroup(
        id: 'list_market',
        name: 'Mercado del mes',
        createdAt: t,
        items: shopping,
      ),
      ShoppingListGroup(
        id: 'list_pharmacy',
        name: 'Farmacia',
        createdAt: t.subtract(const Duration(days: 1)),
        items: const [
          ShoppingItem(id: 'sh_f1', name: 'Vitaminas', quantity: 1, unitPrice: 12.00, currency: CurrencyCode.usd),
          ShoppingItem(id: 'sh_f2', name: 'Protector solar', quantity: 1, unitPrice: 14.50, currency: CurrencyCode.usd),
        ],
      ),
    ];

    final debts = [
      DebtItem(
        id: 'd_1',
        person: 'Carlos Méndez',
        description: 'Préstamo almuerzo',
        kind: DebtKind.owedToMe,
        totalAmount: 20,
        currency: CurrencyCode.usd,
        createdAt: t.subtract(const Duration(days: 4)),
      ),
    ];

    return AppData(
      rates: rates,
      rateHistory: history,
      accounts: accounts,
      categories: defaultCategories(),
      transactions: transactions,
      budgets: budgets,
      goals: goals,
      recurring: recurring,
      casheaPlans: casheaPlans,
      debts: debts,
      shoppingList: shopping,
      shoppingLists: shoppingLists,
      activeShoppingListId: 'list_market',
      sharedGroups: const [],
    );
  }
}
