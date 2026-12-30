import 'package:flutter/material.dart';

class BankPreset {
  final String name;
  final String subtitle;
  final String currencyCode;
  final String typeName;
  final int colorValue;
  final String iconKey;

  const BankPreset({
    required this.name,
    required this.subtitle,
    required this.currencyCode,
    required this.typeName,
    required this.colorValue,
    required this.iconKey,
  });
}

class VenezuelaPresets {
  static const List<BankPreset> accountPresets = [
    BankPreset(
      name: 'Banesco',
      subtitle: 'Banco nacional · Pago Móvil',
      currencyCode: 'ves',
      typeName: 'bank',
      colorValue: 0xFF007934,
      iconKey: 'bank',
    ),
    BankPreset(
      name: 'Mercantil',
      subtitle: 'Banco nacional · Tpago',
      currencyCode: 'ves',
      typeName: 'bank',
      colorValue: 0xFF003B71,
      iconKey: 'bank',
    ),
    BankPreset(
      name: 'Banco de Venezuela',
      subtitle: 'BDV · Pago Móvil',
      currencyCode: 'ves',
      typeName: 'bank',
      colorValue: 0xFFC62828,
      iconKey: 'bank',
    ),
    BankPreset(
      name: 'Provincial (BBVA)',
      subtitle: 'Banco nacional · Dinero Rápido',
      currencyCode: 'ves',
      typeName: 'bank',
      colorValue: 0xFF004481,
      iconKey: 'bank',
    ),
    BankPreset(
      name: 'Bancamiga',
      subtitle: 'Bs. / Cash / Pago Móvil',
      currencyCode: 'ves',
      typeName: 'bank',
      colorValue: 0xFF00838F,
      iconKey: 'bank',
    ),
    BankPreset(
      name: 'BNC',
      subtitle: 'Banco Nacional de Crédito',
      currencyCode: 'ves',
      typeName: 'bank',
      colorValue: 0xFFEF6C00,
      iconKey: 'bank',
    ),
    BankPreset(
      name: 'Efectivo Bs.',
      subtitle: 'Billetes en bolívares',
      currencyCode: 'ves',
      typeName: 'cash',
      colorValue: 0xFF546E7A,
      iconKey: 'cash',
    ),
    BankPreset(
      name: 'Efectivo USD',
      subtitle: 'Dólares físicos',
      currencyCode: 'usd',
      typeName: 'cash',
      colorValue: 0xFF2E7D32,
      iconKey: 'cash',
    ),
    BankPreset(
      name: 'Efectivo EUR',
      subtitle: 'Euros físicos',
      currencyCode: 'eur',
      typeName: 'cash',
      colorValue: 0xFF1565C0,
      iconKey: 'cash',
    ),
    BankPreset(
      name: 'Binance USDT',
      subtitle: 'Cripto · P2P Venezuela',
      currencyCode: 'usdt',
      typeName: 'crypto',
      colorValue: 0xFFD4A017,
      iconKey: 'crypto',
    ),
    BankPreset(
      name: 'Zinli',
      subtitle: 'Billetera digital USD',
      currencyCode: 'usd',
      typeName: 'digitalWallet',
      colorValue: 0xFF6A1B9A,
      iconKey: 'wallet',
    ),
    BankPreset(
      name: 'Wally',
      subtitle: 'Billetera digital USD',
      currencyCode: 'usd',
      typeName: 'digitalWallet',
      colorValue: 0xFF00897B,
      iconKey: 'wallet',
    ),
    BankPreset(
      name: 'Zelle',
      subtitle: 'Cuenta USD USA',
      currencyCode: 'usd',
      typeName: 'international',
      colorValue: 0xFF6D28D9,
      iconKey: 'globe',
    ),
    BankPreset(
      name: 'PayPal',
      subtitle: 'Freelance / pagos globales',
      currencyCode: 'usd',
      typeName: 'international',
      colorValue: 0xFF003087,
      iconKey: 'globe',
    ),
    BankPreset(
      name: 'Facebank',
      subtitle: 'Banco internacional USD',
      currencyCode: 'usd',
      typeName: 'international',
      colorValue: 0xFF0055A5,
      iconKey: 'globe',
    ),
  ];

  static IconData iconFromKey(String key) {
    switch (key) {
      case 'bank':
        return Icons.account_balance_rounded;
      case 'cash':
        return Icons.payments_rounded;
      case 'crypto':
        return Icons.currency_bitcoin_rounded;
      case 'wallet':
        return Icons.account_balance_wallet_rounded;
      case 'globe':
        return Icons.public_rounded;
      case 'food':
        return Icons.restaurant_rounded;
      case 'market':
        return Icons.shopping_cart_rounded;
      case 'transport':
        return Icons.directions_car_rounded;
      case 'health':
        return Icons.local_pharmacy_rounded;
      case 'home':
        return Icons.home_rounded;
      case 'services':
        return Icons.bolt_rounded;
      case 'internet':
        return Icons.wifi_rounded;
      case 'fun':
        return Icons.movie_rounded;
      case 'edu':
        return Icons.school_rounded;
      case 'clothes':
        return Icons.checkroom_rounded;
      case 'pets':
        return Icons.pets_rounded;
      case 'cashea':
        return Icons.calendar_month_rounded;
      case 'gift':
        return Icons.card_giftcard_rounded;
      case 'salary':
        return Icons.work_rounded;
      case 'freelance':
        return Icons.laptop_mac_rounded;
      case 'remittance':
        return Icons.send_rounded;
      case 'exchange':
        return Icons.swap_horiz_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  /// Default static JSON feed hosted in the open-source GitHub repo (optional override in Settings).
  static const String defaultDolarApiUrl = 'https://ve.dolarapi.com/v1/dolares';
  static const String defaultDolarApiEuroUrl = 'https://ve.dolarapi.com/v1/euros';
  static const String defaultRepoRatesUrl =
      'https://raw.githubusercontent.com/ly0tr1x/easy-pocket/main/docs/rates.json';
  static const String defaultRepoUrl =
      'https://github.com/ly0tr1x/easy-pocket';
  static const String defaultBuyMeACoffeeUrl =
      'https://buymeacoffee.com/easypocket';
}
