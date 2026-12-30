// GENERATED from the approved Easy Pocket prototype catalog.
// Maps SUDEBAN Venezuelan banks (27), payment methods (16), BNPL platforms (3),
// and Venezuelan stores, pharmacies, retail, telecom/ISP & subscriptions (62).
import 'package:flutter/material.dart';
import '../../data/models/enums.dart';

class BrandEntry {
  final String id;
  final String name;
  final String code;
  final String group; // pay | credit | ve | super | farmacia | tienda | delivery | servicio | suscripcion
  final List<String> cats;
  final String? assetPath;
  final bool isMonoIcon; // true for Simple Icons white silhouette tinted with fg
  final Color bg;
  final Color fg;
  final String badge;

  const BrandEntry({
    required this.id,
    required this.name,
    this.code = '',
    required this.group,
    this.cats = const [],
    this.assetPath,
    this.isMonoIcon = false,
    required this.bg,
    this.fg = Colors.white,
    required this.badge,
  });

  /// Auto-assigns currency: Venezuelan banks & cash Bs. -> VES; USDT platforms -> USDT; others -> USD.
  CurrencyCode get autoCurrency {
    if (group == 've' || id == 'pagomovil' || id == 'cash_ves') return CurrencyCode.ves;
    if (id == 'binance' || id == 'tether') return CurrencyCode.usdt;
    return CurrencyCode.usd;
  }

  AccountType get accountType {
    if (group == 've') return AccountType.bank;
    if (id == 'cash_usd' || id == 'cash_ves') return AccountType.cash;
    if (id == 'binance' || id == 'tether' || id == 'airtm') return AccountType.crypto;
    if (id == 'zelle' || id == 'wise' || id == 'facebank' || id == 'payoneer') return AccountType.international;
    return AccountType.digitalWallet;
  }
}

class BrandCatalog {
  static const List<BrandEntry> accounts = [
    BrandEntry(id: 'pagomovil', name: 'Pago Móvil', code: 'VE', group: 'pay', assetPath: null, isMonoIcon: false, bg: Color(0xFF0F172A), fg: Color(0xFFFFFFFF), badge: 'PM'),
    BrandEntry(id: 'paypal', name: 'PayPal', code: 'USD', group: 'pay', assetPath: 'assets/logos/si_paypal.png', isMonoIcon: true, bg: Color(0xFF003087), fg: Color(0xFFFFFFFF), badge: 'PA'),
    BrandEntry(id: 'binance', name: 'Binance', code: 'USDT', group: 'pay', assetPath: 'assets/logos/si_binance.png', isMonoIcon: true, bg: Color(0xFF181A20), fg: Color(0xFFF0B90B), badge: 'BI'),
    BrandEntry(id: 'zelle', name: 'Zelle', code: 'USD', group: 'pay', assetPath: 'assets/logos/si_zelle.png', isMonoIcon: true, bg: Color(0xFF6D1ED4), fg: Color(0xFFFFFFFF), badge: 'ZE'),
    BrandEntry(id: 'tether', name: 'Tether USDT', code: 'USDT', group: 'pay', assetPath: 'assets/logos/si_tether.png', isMonoIcon: true, bg: Color(0xFF26A17B), fg: Color(0xFFFFFFFF), badge: 'TE'),
    BrandEntry(id: 'zinli', name: 'Zinli', code: 'USD', group: 'pay', assetPath: 'assets/logos/zinli.png', isMonoIcon: false, bg: Color(0xFF6B21A8), fg: Color(0xFFFFFFFF), badge: 'Z'),
    BrandEntry(id: 'wally', name: 'Wally', code: 'USD', group: 'pay', assetPath: 'assets/logos/wally.png', isMonoIcon: false, bg: Color(0xFF0F766E), fg: Color(0xFFFFFFFF), badge: 'W'),
    BrandEntry(id: 'wise', name: 'Wise', code: 'USD', group: 'pay', assetPath: 'assets/logos/si_wise.png', isMonoIcon: true, bg: Color(0xFF9FE870), fg: Color(0xFF163300), badge: 'WI'),
    BrandEntry(id: 'facebank', name: 'Facebank', code: 'USD', group: 'pay', assetPath: 'assets/logos/facebank.png', isMonoIcon: false, bg: Color(0xFF0055A5), fg: Color(0xFFFFFFFF), badge: 'FB'),
    BrandEntry(id: 'airtm', name: 'Airtm', code: 'USDC', group: 'pay', assetPath: 'assets/logos/airtm.png', isMonoIcon: false, bg: Color(0xFF0EA5E9), fg: Color(0xFFFFFFFF), badge: 'A'),
    BrandEntry(id: 'payoneer', name: 'Payoneer', code: 'USD', group: 'pay', assetPath: 'assets/logos/si_payoneer.png', isMonoIcon: true, bg: Color(0xFF18181B), fg: Color(0xFFFF4800), badge: 'PA'),
    BrandEntry(id: 'mercadopago', name: 'Mercado Pago', code: 'MP', group: 'pay', assetPath: 'assets/logos/si_mercadopago.png', isMonoIcon: true, bg: Color(0xFF009EE3), fg: Color(0xFFFFFFFF), badge: 'ME'),
    BrandEntry(id: 'visa', name: 'Visa', code: 'CARD', group: 'pay', assetPath: 'assets/logos/si_visa.png', isMonoIcon: true, bg: Color(0xFF1434CB), fg: Color(0xFFFFFFFF), badge: 'VI'),
    BrandEntry(id: 'mastercard', name: 'Mastercard', code: 'CARD', group: 'pay', assetPath: 'assets/logos/si_mastercard.png', isMonoIcon: true, bg: Color(0xFF111827), fg: Color(0xFFEB001B), badge: 'MA'),
    BrandEntry(id: 'cash_usd', name: 'Efectivo USD', code: '\$', group: 'pay', assetPath: null, isMonoIcon: false, bg: Color(0xFF166534), fg: Color(0xFFFFFFFF), badge: '\$'),
    BrandEntry(id: 'cash_ves', name: 'Efectivo Bs.', code: 'Bs', group: 'pay', assetPath: null, isMonoIcon: false, bg: Color(0xFF334155), fg: Color(0xFFFFFFFF), badge: 'Bs'),
    BrandEntry(id: 'cashea', name: 'Cashea', code: '14d', group: 'credit', assetPath: 'assets/logos/cashea.png', isMonoIcon: false, bg: Color(0xFFFFE500), fg: Color(0xFF111111), badge: 'C'),
    BrandEntry(id: 'krece', name: 'Krece', code: 'BNPL', group: 'credit', assetPath: 'assets/logos/krece.png', isMonoIcon: false, bg: Color(0xFF111114), fg: Color(0xFF22C55E), badge: 'K'),
    BrandEntry(id: 'ubii', name: 'Ubii', code: 'Niveles', group: 'credit', assetPath: 'assets/logos/ubii.png', isMonoIcon: false, bg: Color(0xFF4F46E5), fg: Color(0xFFFFFFFF), badge: 'U'),
    BrandEntry(id: '0102', name: 'Banco de Venezuela', code: '0102', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFFB91C1C), fg: Color(0xFFFFFFFF), badge: 'BDV'),
    BrandEntry(id: '0104', name: 'Venezolano de Crédito', code: '0104', group: 've', assetPath: 'assets/logos/bvc.png', isMonoIcon: false, bg: Color(0xFF581C3A), fg: Color(0xFFFFFFFF), badge: 'VC'),
    BrandEntry(id: '0105', name: 'Mercantil', code: '0105', group: 've', assetPath: 'assets/logos/mercantil.png', isMonoIcon: false, bg: Color(0xFF003B71), fg: Color(0xFFFFFFFF), badge: 'M'),
    BrandEntry(id: '0108', name: 'BBVA Provincial', code: '0108', group: 've', assetPath: 'assets/logos/provincial.png', isMonoIcon: false, bg: Color(0xFF004481), fg: Color(0xFFFFFFFF), badge: 'BBVA'),
    BrandEntry(id: '0114', name: 'Bancaribe', code: '0114', group: 've', assetPath: 'assets/logos/bancaribe.png', isMonoIcon: false, bg: Color(0xFF0369A1), fg: Color(0xFFFFFFFF), badge: 'BC'),
    BrandEntry(id: '0115', name: 'Banco Exterior', code: '0115', group: 've', assetPath: 'assets/logos/exterior.png', isMonoIcon: false, bg: Color(0xFF1E3A8A), fg: Color(0xFFFFFFFF), badge: 'BE'),
    BrandEntry(id: '0128', name: 'Banco Caroní', code: '0128', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFF0F766E), fg: Color(0xFFFFFFFF), badge: 'CR'),
    BrandEntry(id: '0134', name: 'Banesco', code: '0134', group: 've', assetPath: 'assets/logos/banesco.png', isMonoIcon: false, bg: Color(0xFF007934), fg: Color(0xFFFFFFFF), badge: 'B'),
    BrandEntry(id: '0137', name: 'Banco Sofitasa', code: '0137', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFF065F46), fg: Color(0xFFFFFFFF), badge: 'SF'),
    BrandEntry(id: '0138', name: 'Banco Plaza', code: '0138', group: 've', assetPath: 'assets/logos/plaza.png', isMonoIcon: false, bg: Color(0xFF881337), fg: Color(0xFFFFFFFF), badge: 'PZ'),
    BrandEntry(id: '0146', name: 'Bangente', code: '0146', group: 've', assetPath: 'assets/logos/bangente.png', isMonoIcon: false, bg: Color(0xFF0284C7), fg: Color(0xFFFFFFFF), badge: 'BG'),
    BrandEntry(id: '0151', name: 'BFC Fondo Común', code: '0151', group: 've', assetPath: 'assets/logos/bfc.png', isMonoIcon: false, bg: Color(0xFF1E293B), fg: Color(0xFFFFFFFF), badge: 'BFC'),
    BrandEntry(id: '0156', name: '100% Banco', code: '0156', group: 've', assetPath: 'assets/logos/100banco.png', isMonoIcon: false, bg: Color(0xFF0EA5E9), fg: Color(0xFFFFFFFF), badge: '100%'),
    BrandEntry(id: '0157', name: 'DelSur', code: '0157', group: 've', assetPath: 'assets/logos/delsur.png', isMonoIcon: false, bg: Color(0xFF0C4A6E), fg: Color(0xFFFFFFFF), badge: 'DS'),
    BrandEntry(id: '0163', name: 'Banco del Tesoro', code: '0163', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFF1D4ED8), fg: Color(0xFFFFFFFF), badge: 'BT'),
    BrandEntry(id: '0166', name: 'Banco Agrícola', code: '0166', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFF15803D), fg: Color(0xFFFFFFFF), badge: 'BAV'),
    BrandEntry(id: '0168', name: 'Bancrecer', code: '0168', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFF7E22CE), fg: Color(0xFFFFFFFF), badge: 'BCR'),
    BrandEntry(id: '0169', name: 'R4 Banco Microf.', code: '0169', group: 've', assetPath: 'assets/logos/r4.png', isMonoIcon: false, bg: Color(0xFF111827), fg: Color(0xFFA3E635), badge: 'R4'),
    BrandEntry(id: '0171', name: 'Banco Activo', code: '0171', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFF2563EB), fg: Color(0xFFFFFFFF), badge: 'BA'),
    BrandEntry(id: '0172', name: 'Bancamiga', code: '0172', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFF004D66), fg: Color(0xFFFFFFFF), badge: 'BM'),
    BrandEntry(id: '0173', name: 'B. Int. Desarrollo', code: '0173', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFF334155), fg: Color(0xFFFFFFFF), badge: 'BID'),
    BrandEntry(id: '0174', name: 'Banplus', code: '0174', group: 've', assetPath: 'assets/logos/banplus.png', isMonoIcon: false, bg: Color(0xFF0A6C5D), fg: Color(0xFFFFFFFF), badge: 'B+'),
    BrandEntry(id: '0175', name: 'B. Digital Trab.', code: '0175', group: 've', assetPath: 'assets/logos/bdt.png', isMonoIcon: false, bg: Color(0xFFB91C1C), fg: Color(0xFFFFFFFF), badge: 'BDT'),
    BrandEntry(id: '0177', name: 'BANFANB', code: '0177', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFF14532D), fg: Color(0xFFFFFFFF), badge: 'BFB'),
    BrandEntry(id: '0178', name: 'N58 Banco Digital', code: '0178', group: 've', assetPath: 'assets/logos/n58.png', isMonoIcon: false, bg: Color(0xFF09090B), fg: Color(0xFF60A5FA), badge: 'N58'),
    BrandEntry(id: '0191', name: 'BNC', code: '0191', group: 've', assetPath: 'assets/logos/bnc.png', isMonoIcon: false, bg: Color(0xFF0B3B68), fg: Color(0xFFFFFFFF), badge: 'BNC'),
    BrandEntry(id: '0601', name: 'IMCP', code: '0601', group: 've', assetPath: null, isMonoIcon: false, bg: Color(0xFF475569), fg: Color(0xFFFFFFFF), badge: 'IMCP'),
  ];

  static const List<BrandEntry> merchants = [
    BrandEntry(id: 'elplazas', name: 'Plaza\'s', group: 'super', cats: ['mercado'], assetPath: 'assets/logos/elplazas.png', isMonoIcon: false, bg: Color(0xFF0D6EFD), fg: Color(0xFFFFFFFF), badge: 'PLZ'),
    BrandEntry(id: 'gama', name: 'Excelsior Gama', group: 'super', cats: ['mercado'], assetPath: 'assets/logos/gama.png', isMonoIcon: false, bg: Color(0xFFE31B23), fg: Color(0xFFFFFFFF), badge: 'EG'),
    BrandEntry(id: 'central', name: 'Central Madeirense', group: 'super', cats: ['mercado'], assetPath: 'assets/logos/central.png', isMonoIcon: false, bg: Color(0xFFD9232E), fg: Color(0xFFFFFFFF), badge: 'CM'),
    BrandEntry(id: 'forum', name: 'Forum', group: 'super', cats: ['mercado'], assetPath: 'assets/logos/forum.png', isMonoIcon: false, bg: Color(0xFFF59E0B), fg: Color(0xFFFFFFFF), badge: 'FM'),
    BrandEntry(id: 'makro', name: 'Makro', group: 'super', cats: ['mercado'], assetPath: 'assets/logos/makro.png', isMonoIcon: false, bg: Color(0xFFE11D48), fg: Color(0xFFFFFFFF), badge: 'MK'),
    BrandEntry(id: 'biomercados', name: 'Bio Mercados', group: 'super', cats: ['mercado'], assetPath: 'assets/logos/biomercados.png', isMonoIcon: false, bg: Color(0xFF16A34A), fg: Color(0xFFFFFFFF), badge: 'BIO'),
    BrandEntry(id: 'garzon', name: 'Garzón', group: 'super', cats: ['mercado'], assetPath: 'assets/logos/garzon.png', isMonoIcon: false, bg: Color(0xFFDC2626), fg: Color(0xFFFFFFFF), badge: 'GZ'),
    BrandEntry(id: 'kromi', name: 'Kromi', group: 'super', cats: ['mercado'], assetPath: 'assets/logos/kromi.png', isMonoIcon: false, bg: Color(0xFF0F766E), fg: Color(0xFFFFFFFF), badge: 'KR'),
    BrandEntry(id: 'superfresh', name: 'Superfresh', group: 'super', cats: ['mercado'], assetPath: 'assets/logos/superfresh.png', isMonoIcon: false, bg: Color(0xFF22C55E), fg: Color(0xFFFFFFFF), badge: 'SF'),
    BrandEntry(id: 'luvebras', name: 'Luvebras', group: 'super', cats: ['mercado'], assetPath: 'assets/logos/luvebras.png', isMonoIcon: false, bg: Color(0xFF15803D), fg: Color(0xFFFFFFFF), badge: 'LV'),
    BrandEntry(id: 'unicasa', name: 'Unicasa', group: 'super', cats: ['mercado'], assetPath: null, isMonoIcon: false, bg: Color(0xFFEA580C), fg: Color(0xFFFFFFFF), badge: 'UNI'),
    BrandEntry(id: 'rio', name: 'Río Supermarket', group: 'super', cats: ['mercado'], assetPath: null, isMonoIcon: false, bg: Color(0xFF0284C7), fg: Color(0xFFFFFFFF), badge: 'RÍO'),
    BrandEntry(id: 'farmatodo', name: 'Farmatodo', group: 'farmacia', cats: ['salud', 'mercado'], assetPath: 'assets/logos/farmatodo.png', isMonoIcon: false, bg: Color(0xFF0057B8), fg: Color(0xFFFFFFFF), badge: 'FT'),
    BrandEntry(id: 'farmahorro', name: 'Farmahorro', group: 'farmacia', cats: ['salud'], assetPath: 'assets/logos/farmahorro.png', isMonoIcon: false, bg: Color(0xFF0EA5E9), fg: Color(0xFFFFFFFF), badge: 'FA'),
    BrandEntry(id: 'farmabien', name: 'FarmaBien', group: 'farmacia', cats: ['salud'], assetPath: 'assets/logos/farmabien.png', isMonoIcon: false, bg: Color(0xFF10B981), fg: Color(0xFFFFFFFF), badge: 'FB'),
    BrandEntry(id: 'redvital', name: 'Redvital', group: 'farmacia', cats: ['salud', 'mercado'], assetPath: 'assets/logos/redvital.png', isMonoIcon: false, bg: Color(0xFFE11D48), fg: Color(0xFFFFFFFF), badge: 'RV'),
    BrandEntry(id: 'locatel', name: 'Locatel', group: 'farmacia', cats: ['salud'], assetPath: null, isMonoIcon: false, bg: Color(0xFF059669), fg: Color(0xFFFFFFFF), badge: 'LC'),
    BrandEntry(id: 'traki', name: 'Traki', group: 'tienda', cats: ['ropa', 'hogar', 'cuotas'], assetPath: 'assets/logos/traki.png', isMonoIcon: false, bg: Color(0xFFE11D48), fg: Color(0xFFFFFFFF), badge: 'TK'),
    BrandEntry(id: 'multimax', name: 'Multimax', group: 'tienda', cats: ['hogar', 'cuotas'], assetPath: 'assets/logos/multimax.png', isMonoIcon: false, bg: Color(0xFF1D4ED8), fg: Color(0xFFFFFFFF), badge: 'MX'),
    BrandEntry(id: 'daka', name: 'Daka', group: 'tienda', cats: ['hogar', 'cuotas'], assetPath: 'assets/logos/daka.png', isMonoIcon: false, bg: Color(0xFF0284C7), fg: Color(0xFFFFFFFF), badge: 'DK'),
    BrandEntry(id: 'epa', name: 'EPA', group: 'tienda', cats: ['hogar'], assetPath: 'assets/logos/epa.png', isMonoIcon: false, bg: Color(0xFF2563EB), fg: Color(0xFFFFFFFF), badge: 'EPA'),
    BrandEntry(id: 'ivoo', name: 'Ivoo', group: 'tienda', cats: ['hogar', 'cuotas'], assetPath: 'assets/logos/ivoo.png', isMonoIcon: false, bg: Color(0xFF16A34A), fg: Color(0xFFFFFFFF), badge: 'IV'),
    BrandEntry(id: 'soytechno', name: 'SoyTechno', group: 'tienda', cats: ['hogar', 'cuotas'], assetPath: 'assets/logos/soytechno.png', isMonoIcon: false, bg: Color(0xFF111827), fg: Color(0xFFFFFFFF), badge: 'ST'),
    BrandEntry(id: 'yummy', name: 'Yummy', group: 'delivery', cats: ['comida', 'mercado', 'transporte'], assetPath: 'assets/logos/yummy.png', isMonoIcon: false, bg: Color(0xFF111118), fg: Color(0xFFFFFFFF), badge: 'YM'),
    BrandEntry(id: 'pedidosya', name: 'PedidosYa', group: 'delivery', cats: ['comida', 'mercado'], assetPath: 'assets/logos/pedidosya.png', isMonoIcon: false, bg: Color(0xFFEA044E), fg: Color(0xFFFFFFFF), badge: 'PY'),
    BrandEntry(id: 'ridery', name: 'Ridery', group: 'delivery', cats: ['transporte'], assetPath: null, isMonoIcon: false, bg: Color(0xFF10B981), fg: Color(0xFFFFFFFF), badge: 'RD'),
    BrandEntry(id: 'uber', name: 'Uber', group: 'delivery', cats: ['transporte'], assetPath: 'assets/logos/si_uber.png', isMonoIcon: true, bg: Color(0xFF000000), fg: Color(0xFFFFFFFF), badge: 'UB'),
    BrandEntry(id: 'digitel', name: 'Digitel', group: 'servicio', cats: ['servicios', 'internet'], assetPath: 'assets/logos/digitel.png', isMonoIcon: false, bg: Color(0xFFE11D48), fg: Color(0xFFFFFFFF), badge: '412'),
    BrandEntry(id: 'movistar', name: 'Movistar', group: 'servicio', cats: ['servicios', 'internet'], assetPath: 'assets/logos/si_movistar.png', isMonoIcon: true, bg: Color(0xFF019DF4), fg: Color(0xFFFFFFFF), badge: 'MO'),
    BrandEntry(id: 'movilnet', name: 'Movilnet', group: 'servicio', cats: ['servicios', 'internet'], assetPath: 'assets/logos/movilnet.png', isMonoIcon: false, bg: Color(0xFFF97316), fg: Color(0xFFFFFFFF), badge: '416'),
    BrandEntry(id: 'cantv', name: 'CANTV', group: 'servicio', cats: ['servicios', 'internet'], assetPath: 'assets/logos/cantv.png', isMonoIcon: false, bg: Color(0xFFDC2626), fg: Color(0xFFFFFFFF), badge: 'CN'),
    BrandEntry(id: 'inter', name: 'Inter', group: 'servicio', cats: ['internet', 'servicios'], assetPath: 'assets/logos/inter.png', isMonoIcon: false, bg: Color(0xFF0EA5E9), fg: Color(0xFFFFFFFF), badge: 'INT'),
    BrandEntry(id: 'simpletv', name: 'SimpleTV', group: 'servicio', cats: ['servicios', 'internet'], assetPath: 'assets/logos/simpletv.png', isMonoIcon: false, bg: Color(0xFF7C3AED), fg: Color(0xFFFFFFFF), badge: 'STV'),
    BrandEntry(id: 'fibex', name: 'Fibex', group: 'servicio', cats: ['internet', 'servicios'], assetPath: 'assets/logos/fibex.png', isMonoIcon: false, bg: Color(0xFF2563EB), fg: Color(0xFFFFFFFF), badge: 'FBX'),
    BrandEntry(id: 'thundernet', name: 'Thundernet', group: 'servicio', cats: ['internet', 'servicios'], assetPath: 'assets/logos/thundernet.png', isMonoIcon: false, bg: Color(0xFF0284C7), fg: Color(0xFFFFFFFF), badge: 'TN'),
    BrandEntry(id: 'netcomplus', name: 'Netcom Plus', group: 'servicio', cats: ['internet', 'servicios'], assetPath: 'assets/logos/netcomplus.png', isMonoIcon: false, bg: Color(0xFF0F172A), fg: Color(0xFFFFFFFF), badge: 'NCP'),
    BrandEntry(id: 'vnet', name: 'VNET', group: 'servicio', cats: ['internet', 'servicios'], assetPath: 'assets/logos/vnet.png', isMonoIcon: false, bg: Color(0xFF0369A1), fg: Color(0xFFFFFFFF), badge: 'VN'),
    BrandEntry(id: 'netuno', name: 'NetUno', group: 'servicio', cats: ['internet', 'servicios'], assetPath: null, isMonoIcon: false, bg: Color(0xFFF59E0B), fg: Color(0xFFFFFFFF), badge: 'NU'),
    BrandEntry(id: 'corpoelec', name: 'Corpoelec', group: 'servicio', cats: ['servicios', 'hogar'], assetPath: 'assets/logos/corpoelec.png', isMonoIcon: false, bg: Color(0xFFB91C1C), fg: Color(0xFFFFFFFF), badge: 'CE'),
    BrandEntry(id: 'netflix', name: 'Netflix', group: 'suscripcion', cats: ['servicios', 'salidas', 'internet'], assetPath: 'assets/logos/si_netflix.png', isMonoIcon: true, bg: Color(0xFF141414), fg: Color(0xFFE50914), badge: 'NE'),
    BrandEntry(id: 'spotify', name: 'Spotify', group: 'suscripcion', cats: ['servicios', 'salidas', 'internet'], assetPath: 'assets/logos/si_spotify.png', isMonoIcon: true, bg: Color(0xFF111111), fg: Color(0xFF1DB954), badge: 'SP'),
    BrandEntry(id: 'youtube', name: 'YouTube', group: 'suscripcion', cats: ['servicios', 'salidas', 'internet'], assetPath: 'assets/logos/si_youtube.png', isMonoIcon: true, bg: Color(0xFFFF0000), fg: Color(0xFFFFFFFF), badge: 'YO'),
    BrandEntry(id: 'disneyplus', name: 'Disney+', group: 'suscripcion', cats: ['servicios', 'salidas'], assetPath: 'assets/logos/disneyplus_fav.png', isMonoIcon: false, bg: Color(0xFF0B1A4A), fg: Color(0xFFFFFFFF), badge: 'D+'),
    BrandEntry(id: 'max', name: 'Max', group: 'suscripcion', cats: ['servicios', 'salidas'], assetPath: 'assets/logos/si_max.png', isMonoIcon: true, bg: Color(0xFF002BE7), fg: Color(0xFFFFFFFF), badge: 'MA'),
    BrandEntry(id: 'prime', name: 'Prime Video', group: 'suscripcion', cats: ['servicios', 'salidas'], assetPath: 'assets/logos/prime_fav.png', isMonoIcon: false, bg: Color(0xFF00A8E1), fg: Color(0xFFFFFFFF), badge: 'PV'),
    BrandEntry(id: 'icloud', name: 'iCloud / Apple', group: 'suscripcion', cats: ['servicios', 'internet'], assetPath: 'assets/logos/si_icloud.png', isMonoIcon: true, bg: Color(0xFF3693F3), fg: Color(0xFFFFFFFF), badge: 'IC'),
    BrandEntry(id: 'googleone', name: 'Google One', group: 'suscripcion', cats: ['servicios', 'internet'], assetPath: 'assets/logos/si_google.png', isMonoIcon: true, bg: Color(0xFFFFFFFF), fg: Color(0xFF4285F4), badge: 'GO'),
    BrandEntry(id: 'chatgpt', name: 'ChatGPT', group: 'suscripcion', cats: ['servicios', 'educacion', 'internet'], assetPath: 'assets/logos/si_openai.png', isMonoIcon: true, bg: Color(0xFF10A37F), fg: Color(0xFFFFFFFF), badge: 'CH'),
    BrandEntry(id: 'crunchyroll', name: 'Crunchyroll', group: 'suscripcion', cats: ['servicios', 'salidas'], assetPath: 'assets/logos/si_crunchyroll.png', isMonoIcon: true, bg: Color(0xFFF47521), fg: Color(0xFFFFFFFF), badge: 'CR'),
    BrandEntry(id: 'paramount', name: 'Paramount+', group: 'suscripcion', cats: ['servicios', 'salidas'], assetPath: 'assets/logos/si_paramountplus.png', isMonoIcon: true, bg: Color(0xFF0064FF), fg: Color(0xFFFFFFFF), badge: 'PA'),
    BrandEntry(id: 'playstation', name: 'PlayStation', group: 'suscripcion', cats: ['salidas', 'servicios'], assetPath: 'assets/logos/si_playstation.png', isMonoIcon: true, bg: Color(0xFF003791), fg: Color(0xFFFFFFFF), badge: 'PL'),
    BrandEntry(id: 'steam', name: 'Steam', group: 'suscripcion', cats: ['salidas'], assetPath: 'assets/logos/si_steam.png', isMonoIcon: true, bg: Color(0xFF171A21), fg: Color(0xFFFFFFFF), badge: 'ST'),
    BrandEntry(id: 'twitch', name: 'Twitch', group: 'suscripcion', cats: ['salidas', 'servicios'], assetPath: 'assets/logos/si_twitch.png', isMonoIcon: true, bg: Color(0xFF9146FF), fg: Color(0xFFFFFFFF), badge: 'TW'),
    BrandEntry(id: 'discord', name: 'Discord', group: 'suscripcion', cats: ['servicios', 'salidas'], assetPath: 'assets/logos/si_discord.png', isMonoIcon: true, bg: Color(0xFF5865F2), fg: Color(0xFFFFFFFF), badge: 'DI'),
    BrandEntry(id: 'telegram', name: 'Telegram', group: 'suscripcion', cats: ['servicios'], assetPath: 'assets/logos/si_telegram.png', isMonoIcon: true, bg: Color(0xFF26A5E4), fg: Color(0xFFFFFFFF), badge: 'TE'),
    BrandEntry(id: 'canva', name: 'Canva', group: 'suscripcion', cats: ['servicios', 'educacion'], assetPath: 'assets/logos/si_canva.png', isMonoIcon: true, bg: Color(0xFF00C4CC), fg: Color(0xFFFFFFFF), badge: 'CA'),
    BrandEntry(id: 'notion', name: 'Notion', group: 'suscripcion', cats: ['servicios', 'educacion'], assetPath: 'assets/logos/si_notion.png', isMonoIcon: true, bg: Color(0xFF111118), fg: Color(0xFFFFFFFF), badge: 'NO'),
    BrandEntry(id: 'figma', name: 'Figma', group: 'suscripcion', cats: ['servicios', 'educacion'], assetPath: 'assets/logos/si_figma.png', isMonoIcon: true, bg: Color(0xFF1E1E1E), fg: Color(0xFFA259FF), badge: 'FI'),
    BrandEntry(id: 'dropbox', name: 'Dropbox', group: 'suscripcion', cats: ['servicios'], assetPath: 'assets/logos/si_dropbox.png', isMonoIcon: true, bg: Color(0xFF0061FF), fg: Color(0xFFFFFFFF), badge: 'DR'),
    BrandEntry(id: 'duolingo', name: 'Duolingo', group: 'suscripcion', cats: ['educacion', 'servicios'], assetPath: 'assets/logos/si_duolingo.png', isMonoIcon: true, bg: Color(0xFF58CC02), fg: Color(0xFFFFFFFF), badge: 'DU'),
    BrandEntry(id: 'soundcloud', name: 'SoundCloud', group: 'suscripcion', cats: ['salidas', 'servicios'], assetPath: 'assets/logos/si_soundcloud.png', isMonoIcon: true, bg: Color(0xFFFF5500), fg: Color(0xFFFFFFFF), badge: 'SO'),
    BrandEntry(id: 'amazon', name: 'Amazon', group: 'suscripcion', cats: ['ropa', 'hogar'], assetPath: 'assets/logos/si_amazon.png', isMonoIcon: true, bg: Color(0xFF232F3E), fg: Color(0xFFFF9900), badge: 'AM'),
  ];

  static List<BrandEntry> get veBanks => accounts.where((e) => e.group == 've').toList();
  static List<BrandEntry> get paymentMethods => accounts.where((e) => e.group == 'pay').toList();
  static List<BrandEntry> get creditPlatforms => accounts.where((e) => e.group == 'credit').toList();

  static BrandEntry? findById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final e in accounts) {
      if (e.id == id) return e;
    }
    for (final e in merchants) {
      if (e.id == id) return e;
    }
    return null;
  }

  static BrandEntry? matchByName(String text) {
    final lower = text.toLowerCase();
    if (lower.isEmpty) return null;
    // Prioritize exact merchant matches first, then banks/payments.
    for (final e in [...merchants, ...accounts]) {
      final n = e.name.toLowerCase();
      if (lower.contains(n) || (e.id.length > 3 && lower.contains(e.id.toLowerCase()))) {
        return e;
      }
    }
    if (lower.contains('plaza') && lower.contains('s')) return findById('elplazas');
    if (lower.contains('excelsior') || lower.contains('gama')) return findById('gama');
    if (lower.contains('bdv') || lower.contains('venezuela')) return findById('0102');
    if (lower.contains('provincial') || lower.contains('bbva')) return findById('0108');
    if (lower.contains('pago movil') || lower.contains('pago móvil')) return findById('pagomovil');
    if (lower.contains('cashea')) return findById('cashea');
    if (lower.contains('krece')) return findById('krece');
    if (lower.contains('ubii')) return findById('ubii');
    return null;
  }

  static List<BrandEntry> merchantsForCategory(String categoryId) {
    final slug = categoryId.replaceFirst('cat_', '');
    final mapped = switch (slug) {
      'market' => 'mercado',
      'food' => 'comida',
      'transport' => 'transporte',
      'health' => 'salud',
      'home' => 'hogar',
      'services' => 'servicios',
      'internet' => 'internet',
      'cashea' => 'cuotas',
      'fun' => 'salidas',
      'edu' => 'educacion',
      'clothes' => 'ropa',
      _ => slug,
    };
    final hits = merchants.where((m) => m.cats.contains(mapped)).toList();
    return hits.isNotEmpty ? hits : merchants.take(12).toList();
  }
}
