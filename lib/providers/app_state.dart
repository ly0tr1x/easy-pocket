import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/services/rate_service.dart';
import '../core/services/security_service.dart';
import '../core/utils/currency_math.dart';
import '../data/database/local_database.dart';
import '../data/database/seed_data.dart';
import '../data/models/account.dart';
import '../data/models/budget.dart';
import '../data/models/cashea_plan.dart';
import '../data/models/category.dart';
import '../data/models/debt_item.dart';
import '../data/models/enums.dart';
import '../data/models/recurring_item.dart';
import '../data/models/savings_goal.dart';
import '../data/models/shared_expense.dart';
import '../data/models/shopping_item.dart';
import '../data/models/transaction.dart';

const _uuid = Uuid();

final securityServiceProvider = Provider<SecurityService>(
  (ref) => SecurityService(),
);

final rateServiceProvider = Provider<RateService>((ref) => RateService());

final localDbProvider = Provider<LocalDatabase>(
  (ref) => LocalDatabase(security: ref.read(securityServiceProvider)),
);

final appStateProvider = NotifierProvider<AppStateNotifier, AppData>(
  AppStateNotifier.new,
);

class AppStateNotifier extends Notifier<AppData> {
  bool _loaded = false;
  bool get isLoaded => _loaded;

  @override
  AppData build() {
    return SeedData.createInitial();
  }

  Future<void> initialize() async {
    final loaded = await ref.read(localDbProvider).load();
    state = loaded;
    _loaded = true;
  }

  Future<void> _commit(AppData next) async {
    state = next;
    await ref.read(localDbProvider).save(next);
  }

  // --- Display & preferences ---

  Future<void> toggleHideBalances() =>
      _commit(state.copyWith(hideBalances: !state.hideBalances));

  Future<void> setDisplayCurrency(CurrencyCode currency) =>
      _commit(state.copyWith(displayCurrency: currency));

  Future<void> setDefaultRateSource(RateSource source) =>
      _commit(state.copyWith(defaultRateSource: source));

  Future<void> setThemeMode(AppThemeMode mode) =>
      _commit(state.copyWith(themeMode: mode));

  Future<void> setShowAdBanner(bool show) =>
      _commit(state.copyWith(showAdBanner: show));

  Future<void> setCustomRatesUrl(String url) =>
      _commit(state.copyWith(customRatesUrl: url.trim()));

  Future<void> setBiometricEnabled(bool enabled) =>
      _commit(state.copyWith(biometricEnabled: enabled));

  Future<void> setPinEnabled(bool enabled) =>
      _commit(state.copyWith(pinEnabled: enabled));

  Future<void> setAuthSession({
    required String provider,
    required String label,
  }) =>
      _commit(state.copyWith(authProvider: provider, userLabel: label));

  Future<void> signOut() =>
      _commit(state.copyWith(authProvider: '', userLabel: ''));

  Future<void> setNotifEnabled(bool enabled) =>
      _commit(state.copyWith(notifEnabled: enabled));

  Future<void> setNotifMode(String mode) =>
      _commit(state.copyWith(notifMode: mode));

  Future<void> toggleNotifApp(String brandId, bool enabled) {
    final next = Map<String, bool>.from(state.notifApps);
    next[brandId] = enabled;
    return _commit(state.copyWith(notifApps: next));
  }

  Future<void> setAlertsEnabled(bool enabled) =>
      _commit(state.copyWith(alertsEnabled: enabled));

  Future<void> setAlertThresholdPct(int pct) =>
      _commit(state.copyWith(alertThresholdPct: pct));

  Future<void> setAlertOnBudget(bool v) =>
      _commit(state.copyWith(alertOnBudget: v));

  Future<void> setAlertOutOfBudget(bool v) =>
      _commit(state.copyWith(alertOutOfBudget: v));

  Future<void> setAlertOnPace(bool v) =>
      _commit(state.copyWith(alertOnPace: v));

  // --- Exchange rates ---

  Future<String> refreshRates() async {
    final service = ref.read(rateServiceProvider);
    final res = await service.fetchLatest(
      current: state.rates,
      currentHistory: state.rateHistory,
      customJsonUrl:
          state.customRatesUrl.isNotEmpty ? state.customRatesUrl : null,
    );
    await _commit(state.copyWith(rates: res.snapshot, rateHistory: res.history));
    return res.message;
  }

  Future<void> updateManualRates({
    double? bcvUsd,
    double? bcvEur,
    double? usdtP2p,
    double? manualRate,
  }) async {
    final next = state.rates.copyWith(
      bcvUsd: bcvUsd,
      bcvEur: bcvEur,
      usdtP2p: usdtP2p,
      manualRate: manualRate,
      updatedAt: DateTime.now(),
      sourceLabel: 'ajuste manual',
    );
    await _commit(state.copyWith(rates: next));
  }

  Future<void> pushCalcHistory(String entry) async {
    final updated = [entry, ...state.calcHistory].take(30).toList();
    await _commit(state.copyWith(calcHistory: updated));
  }

  Future<void> clearCalcHistory() =>
      _commit(state.copyWith(calcHistory: const []));

  // --- Accounts ---

  Future<void> addAccount(Account account) =>
      _commit(state.copyWith(accounts: [...state.accounts, account]));

  Future<void> updateAccount(Account account) {
    final list = state.accounts
        .map((a) => a.id == account.id ? account : a)
        .toList();
    return _commit(state.copyWith(accounts: list));
  }

  Future<void> deleteAccount(String id) {
    final list = state.accounts.where((a) => a.id != id).toList();
    return _commit(state.copyWith(accounts: list));
  }

  // --- Categories ---

  Future<void> addCategory(FinanceCategory category) =>
      _commit(state.copyWith(categories: [...state.categories, category]));

  // --- Transactions (updates account balances atomically) ---

  Future<void> addTransaction(MoneyTransaction tx) async {
    final accounts = _applyTransactionToAccounts(state.accounts, tx, revert: false);
    final txs = [tx, ...state.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    await _commit(state.copyWith(accounts: accounts, transactions: txs));
  }

  Future<void> deleteTransaction(String id) async {
    final idx = state.transactions.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    final tx = state.transactions[idx];
    final accounts = _applyTransactionToAccounts(state.accounts, tx, revert: true);
    final txs = state.transactions.where((t) => t.id != id).toList();
    await _commit(state.copyWith(accounts: accounts, transactions: txs));
  }

  List<Account> _applyTransactionToAccounts(
    List<Account> currentAccounts,
    MoneyTransaction tx, {
    required bool revert,
  }) {
    final sign = revert ? -1.0 : 1.0;
    final accounts = List<Account>.from(currentAccounts);

    void adjust(String accountId, double deltaInCurrency, CurrencyCode txCur) {
      final i = accounts.indexWhere((a) => a.id == accountId);
      if (i < 0) return;
      final acc = accounts[i];
      final deltaInAccCurrency = txCur == acc.currency
          ? deltaInCurrency
          : CurrencyMath.convert(
              deltaInCurrency,
              txCur,
              acc.currency,
              state.rates,
              usdReference: tx.rateSource,
            );
      accounts[i] = acc.copyWith(
        balance: double.parse(
          (acc.balance + deltaInAccCurrency).toStringAsFixed(2),
        ),
      );
    }

    if (tx.mixedSplits.isNotEmpty && tx.type == TxType.expense) {
      for (final s in tx.mixedSplits) {
        adjust(s.accountId, -sign * s.amount, s.currency);
      }
      if (tx.feeAmount + tx.igtfAmount > 0) {
        adjust(tx.accountId, -sign * (tx.feeAmount + tx.igtfAmount), tx.currency);
      }
      return accounts;
    }

    switch (tx.type) {
      case TxType.expense:
        adjust(tx.accountId, -sign * tx.totalWithExtras, tx.currency);
      case TxType.income:
        adjust(tx.accountId, sign * (tx.amount - tx.feeAmount), tx.currency);
      case TxType.transfer:
        adjust(tx.accountId, -sign * tx.totalWithExtras, tx.currency);
        if (tx.toAccountId != null) {
          adjust(
            tx.toAccountId!,
            sign * (tx.receivedAmount ?? tx.amount),
            tx.receivedCurrency ?? tx.currency,
          );
        }
    }
    return accounts;
  }

  // --- Budgets ---

  Future<void> addBudget(Budget b) =>
      _commit(state.copyWith(budgets: [...state.budgets, b]));

  Future<void> deleteBudget(String id) =>
      _commit(state.copyWith(budgets: state.budgets.where((b) => b.id != id).toList()));

  // --- Savings Goals ---

  Future<void> addGoal(SavingsGoal g) =>
      _commit(state.copyWith(goals: [...state.goals, g]));

  Future<void> contributeGoal(String id, double amount) {
    final goals = state.goals
        .map(
          (g) => g.id == id
              ? g.copyWith(savedAmount: g.savedAmount + amount)
              : g,
        )
        .toList();
    return _commit(state.copyWith(goals: goals));
  }

  Future<void> deleteGoal(String id) =>
      _commit(state.copyWith(goals: state.goals.where((g) => g.id != id).toList()));

  // --- Recurring ---

  Future<void> addRecurring(RecurringItem item) =>
      _commit(state.copyWith(recurring: [...state.recurring, item]));

  Future<void> deleteRecurring(String id) => _commit(
        state.copyWith(
          recurring: state.recurring.where((r) => r.id != id).toList(),
        ),
      );

  Future<void> recordRecurringNow(String id) async {
    final idx = state.recurring.indexWhere((r) => r.id == id);
    if (idx < 0) return;
    final item = state.recurring[idx];
    final rate = CurrencyMath.vesPerUnit(state.rates, state.defaultRateSource);
    final tx = MoneyTransaction(
      id: _uuid.v4(),
      type: item.isIncome ? TxType.income : TxType.expense,
      title: item.title,
      note: 'Pago recurrente',
      accountId: item.accountId,
      categoryId: item.categoryId,
      amount: item.amount,
      currency: item.currency,
      rateSource: state.defaultRateSource,
      rateUsed: rate,
      date: DateTime.now(),
    );
    final nextDate = item.nextDueDate.add(Duration(days: item.intervalDays));
    final updatedRec = state.recurring
        .map((r) => r.id == id ? r.copyWith(nextDueDate: nextDate) : r)
        .toList();
    final accounts = _applyTransactionToAccounts(state.accounts, tx, revert: false);
    final txs = [tx, ...state.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    await _commit(
      state.copyWith(
        accounts: accounts,
        transactions: txs,
        recurring: updatedRec,
      ),
    );
  }

  // --- Cashea ---

  Future<void> addCasheaPlan(CasheaPlan plan, {String? initialAccountId}) async {
    var accounts = state.accounts;
    var txs = state.transactions;
    if (initialAccountId != null && plan.installments.isNotEmpty) {
      final first = plan.installments.first;
      if (first.paid && first.amountUsd > 0) {
        final rate = CurrencyMath.vesPerUnit(state.rates, plan.rateSource);
        final tx = MoneyTransaction(
          id: _uuid.v4(),
          type: TxType.expense,
          title: 'Inicial ${plan.platformLabel} · ${plan.merchant}',
          note: 'Compra total \$${plan.totalUsd.toStringAsFixed(2)}',
          accountId: initialAccountId,
          categoryId: 'cat_cashea',
          amount: first.amountUsd,
          currency: CurrencyCode.usd,
          rateSource: plan.rateSource,
          rateUsed: rate,
          date: plan.purchaseDate,
        );
        accounts = _applyTransactionToAccounts(accounts, tx, revert: false);
        txs = [tx, ...txs]..sort((a, b) => b.date.compareTo(a.date));
      }
    }
    await _commit(
      state.copyWith(
        casheaPlans: [plan, ...state.casheaPlans],
        accounts: accounts,
        transactions: txs,
      ),
    );
  }

  Future<void> payCasheaInstallment({
    required String planId,
    required int installmentNumber,
    required String accountId,
    required CurrencyCode payCurrency,
    required RateSource rateSource,
  }) async {
    final pIdx = state.casheaPlans.indexWhere((p) => p.id == planId);
    if (pIdx < 0) return;
    final plan = state.casheaPlans[pIdx];
    final rate = CurrencyMath.vesPerUnit(state.rates, rateSource);
    CasheaInstallment? target;
    final updatedInstallments = plan.installments.map((inst) {
      if (inst.number == installmentNumber && !inst.paid) {
        target = inst;
        return inst.copyWith(
          paid: true,
          paidAt: DateTime.now(),
          paidRateUsed: rate,
        );
      }
      return inst;
    }).toList();
    if (target == null) return;

    final payAmount = payCurrency == CurrencyCode.ves
        ? double.parse((target!.amountUsd * rate).toStringAsFixed(2))
        : target!.amountUsd;

    final tx = MoneyTransaction(
      id: _uuid.v4(),
      type: TxType.expense,
      title: '${target!.label} ${plan.platformLabel} · ${plan.merchant}',
      note: 'Equivalente \$${target!.amountUsd.toStringAsFixed(2)} a Bs. ${rate.toStringAsFixed(2)}',
      accountId: accountId,
      categoryId: 'cat_cashea',
      amount: payAmount,
      currency: payCurrency,
      rateSource: rateSource,
      rateUsed: rate,
      date: DateTime.now(),
    );

    final updatedPlans = state.casheaPlans
        .map((p) =>
            p.id == planId ? p.copyWith(installments: updatedInstallments) : p)
        .toList();
    final accounts = _applyTransactionToAccounts(state.accounts, tx, revert: false);
    final txs = [tx, ...state.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));

    await _commit(
      state.copyWith(
        casheaPlans: updatedPlans,
        accounts: accounts,
        transactions: txs,
      ),
    );
  }

  Future<void> deleteCasheaPlan(String id) => _commit(
        state.copyWith(
          casheaPlans: state.casheaPlans.where((p) => p.id != id).toList(),
        ),
      );

  // --- Debts ---

  Future<void> addDebt(DebtItem d) =>
      _commit(state.copyWith(debts: [d, ...state.debts]));

  Future<void> addDebtPayment(
    String debtId,
    double amount,
    CurrencyCode currency, {
    String? accountId,
  }) async {
    final idx = state.debts.indexWhere((d) => d.id == debtId);
    if (idx < 0) return;
    final debt = state.debts[idx];
    final rate = CurrencyMath.vesPerUnit(state.rates, state.defaultRateSource);
    final paymentAmountInDebtCur = CurrencyMath.convert(
      amount,
      currency,
      debt.currency,
      state.rates,
      usdReference: state.defaultRateSource,
    );
    final payment = DebtPayment(
      id: _uuid.v4(),
      amount: double.parse(paymentAmountInDebtCur.toStringAsFixed(2)),
      currency: debt.currency,
      date: DateTime.now(),
      rateUsed: rate,
    );
    final updatedDebts = state.debts
        .map((d) => d.id == debtId
            ? d.copyWith(payments: [...d.payments, payment])
            : d)
        .toList();

    var accounts = state.accounts;
    var txs = state.transactions;
    if (accountId != null) {
      final tx = MoneyTransaction(
        id: _uuid.v4(),
        type: debt.kind == DebtKind.owedToMe ? TxType.income : TxType.expense,
        title: debt.kind == DebtKind.owedToMe
            ? 'Cobro · ${debt.person}'
            : 'Pago deuda · ${debt.person}',
        note: debt.description,
        accountId: accountId,
        categoryId: debt.kind == DebtKind.owedToMe ? 'cat_other_in' : 'cat_transfer',
        amount: amount,
        currency: currency,
        rateSource: state.defaultRateSource,
        rateUsed: rate,
        date: DateTime.now(),
      );
      accounts = _applyTransactionToAccounts(accounts, tx, revert: false);
      txs = [tx, ...txs]..sort((a, b) => b.date.compareTo(a.date));
    }
    await _commit(
      state.copyWith(debts: updatedDebts, accounts: accounts, transactions: txs),
    );
  }

  Future<void> deleteDebt(String id) =>
      _commit(state.copyWith(debts: state.debts.where((d) => d.id != id).toList()));

  // --- Shopping List ---

  Future<void> addShoppingItem(ShoppingItem item) =>
      _commit(state.copyWith(shoppingList: [...state.shoppingList, item]));

  Future<void> toggleShoppingItem(String id) {
    final list = state.shoppingList
        .map((i) => i.id == id ? i.copyWith(checked: !i.checked) : i)
        .toList();
    return _commit(state.copyWith(shoppingList: list));
  }

  Future<void> deleteShoppingItem(String id) => _commit(
        state.copyWith(
          shoppingList: state.shoppingList.where((i) => i.id != id).toList(),
        ),
      );

  Future<void> convertShoppingToExpense({
    required String accountId,
    required RateSource rateSource,
    required bool onlyChecked,
  }) async {
    final items = onlyChecked
        ? state.shoppingList.where((i) => i.checked).toList()
        : state.shoppingList;
    if (items.isEmpty) return;

    final rate = CurrencyMath.vesPerUnit(state.rates, rateSource);
    var totalUsd = 0.0;
    for (final it in items) {
      totalUsd += CurrencyMath.convert(
        it.lineTotal,
        it.currency,
        CurrencyCode.usd,
        state.rates,
        usdReference: rateSource,
      );
    }
    final acc = state.accounts.firstWhere((a) => a.id == accountId);
    final payAmt = acc.currency == CurrencyCode.ves
        ? totalUsd * rate
        : CurrencyMath.convert(
            totalUsd,
            CurrencyCode.usd,
            acc.currency,
            state.rates,
            usdReference: rateSource,
          );

    final tx = MoneyTransaction(
      id: _uuid.v4(),
      type: TxType.expense,
      title: 'Mercado (${items.length} ítems)',
      note: items.map((e) => e.name).join(', '),
      accountId: accountId,
      categoryId: 'cat_market',
      amount: double.parse(payAmt.toStringAsFixed(2)),
      currency: acc.currency,
      rateSource: rateSource,
      rateUsed: rate,
      date: DateTime.now(),
    );

    final remaining = onlyChecked
        ? state.shoppingList.where((i) => !i.checked).toList()
        : const <ShoppingItem>[];
    final accounts = _applyTransactionToAccounts(state.accounts, tx, revert: false);
    final txs = [tx, ...state.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    await _commit(
      state.copyWith(
        accounts: accounts,
        transactions: txs,
        shoppingList: remaining,
      ),
    );
  }

  // --- Shared Expenses ---

  Future<void> addSharedGroup(SharedGroup group) =>
      _commit(state.copyWith(sharedGroups: [...state.sharedGroups, group]));

  Future<void> addSharedExpense(String groupId, SharedExpenseEntry entry) {
    final groups = state.sharedGroups
        .map((g) => g.id == groupId
            ? g.copyWith(expenses: [entry, ...g.expenses])
            : g)
        .toList();
    return _commit(state.copyWith(sharedGroups: groups));
  }

  Future<void> deleteSharedGroup(String id) => _commit(
        state.copyWith(
          sharedGroups: state.sharedGroups.where((g) => g.id != id).toList(),
        ),
      );

  // --- Import / Export / Reset ---

  String exportPlainJson() => jsonEncode(state.toJson());

  Future<void> restoreFromJson(String rawJson) async {
    final restored = AppData.fromJson(jsonDecode(rawJson) as Map<String, dynamic>);
    await _commit(restored);
  }

  Future<void> importTransactionsBulk(List<MoneyTransaction> txs) async {
    var accounts = state.accounts;
    for (final tx in txs) {
      accounts = _applyTransactionToAccounts(accounts, tx, revert: false);
    }
    final merged = [...txs, ...state.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    await _commit(state.copyWith(accounts: accounts, transactions: merged));
  }

  Future<void> resetAllData() async {
    await ref.read(localDbProvider).clearAll();
    final fresh = SeedData.createInitial();
    await _commit(fresh);
  }

  // --- Computed helpers ---

  double netWorthIn(CurrencyCode target) {
    return state.accounts
        .where((a) => a.includeInTotal)
        .fold<double>(
          0,
          (sum, acc) =>
              sum +
              CurrencyMath.convert(
                acc.balance,
                acc.currency,
                target,
                state.rates,
                usdReference: state.defaultRateSource,
              ),
        );
  }

  double totalVesBalance() => state.accounts
      .where((a) => a.currency == CurrencyCode.ves && a.balance > 0)
      .fold<double>(0, (sum, a) => sum + a.balance);

  double totalPendingCasheaUsd() => state.casheaPlans
      .fold<double>(0, (sum, p) => sum + p.remainingUsd);

  FinanceCategory categoryById(String id) => state.categories.firstWhere(
        (c) => c.id == id,
        orElse: () => const FinanceCategory(
          id: 'cat_unknown',
          name: 'General',
          iconKey: 'category',
          colorValue: 0xFF64748B,
        ),
      );

  Account? accountById(String id) {
    for (final a in state.accounts) {
      if (a.id == id) return a;
    }
    return null;
  }
}
