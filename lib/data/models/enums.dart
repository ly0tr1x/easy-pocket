enum CurrencyCode {
  ves('VES', 'Bs.', 'Bolívares'),
  usd('USD', '\$', 'Dólares'),
  usdt('USDT', '₮', 'Tether (USDT)'),
  eur('EUR', '€', 'Euros');

  final String code;
  final String symbol;
  final String label;

  const CurrencyCode(this.code, this.symbol, this.label);

  static CurrencyCode fromString(String value) {
    return CurrencyCode.values.firstWhere(
      (e) => e.name == value.toLowerCase() || e.code == value.toUpperCase(),
      orElse: () => CurrencyCode.usd,
    );
  }
}

enum RateSource {
  bcvUsd('BCV USD', 'Tasa oficial BCV'),
  bcvEur('BCV EUR', 'Euro oficial BCV'),
  usdtP2p('USDT P2P', 'Referencia Binance P2P'),
  manual('Manual', 'Tasa personalizada');

  final String shortLabel;
  final String description;

  const RateSource(this.shortLabel, this.description);

  static RateSource fromString(String value) {
    return RateSource.values.firstWhere(
      (e) => e.name == value,
      orElse: () => RateSource.bcvUsd,
    );
  }
}

enum AccountType {
  bank('Banco nacional'),
  cash('Efectivo'),
  crypto('Cripto / P2P'),
  digitalWallet('Billetera digital'),
  international('Cuenta internacional');

  final String label;
  const AccountType(this.label);

  static AccountType fromString(String value) {
    return AccountType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AccountType.bank,
    );
  }
}

enum TxType {
  expense('Gasto'),
  income('Ingreso'),
  transfer('Transferencia / P2P');

  final String label;
  const TxType(this.label);

  static TxType fromString(String value) {
    return TxType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TxType.expense,
    );
  }
}

enum BudgetPeriod {
  weekly('Semanal'),
  biweekly('Quincenal (15 y último)'),
  monthly('Mensual');

  final String label;
  const BudgetPeriod(this.label);

  static BudgetPeriod fromString(String value) {
    return BudgetPeriod.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BudgetPeriod.monthly,
    );
  }
}

enum DebtKind {
  owedToMe('Me deben'),
  iOwe('Debo');

  final String label;
  const DebtKind(this.label);

  static DebtKind fromString(String value) {
    return DebtKind.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DebtKind.owedToMe,
    );
  }
}

enum AppThemeMode {
  system('Sistema'),
  light('Claro'),
  dark('Oscuro');

  final String label;
  const AppThemeMode(this.label);

  static AppThemeMode fromString(String value) {
    return AppThemeMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AppThemeMode.system,
    );
  }
}
