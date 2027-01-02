import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/account.dart';
import '../../data/models/category.dart';
import '../../data/models/enums.dart';
import '../../data/models/transaction.dart';
import '../constants/brand_catalog.dart';
import 'smart_categorizer.dart';

/// Persists user's voice corrections locally so the app learns their speech & shortcuts.
class VoiceMemory {
  static const _prefsKey = 'easy_pocket_voice_memory_v1';

  final Map<String, String> merchantAliases; // normalized spoken token -> BrandEntry.id
  final Map<String, String> accountAliases; // normalized spoken token -> Account.id
  final Map<String, String> phraseTypes; // normalized keyword -> 'income' | 'expense'
  final Map<String, String> phraseCategories; // normalized keyword -> categoryId

  VoiceMemory({
    Map<String, String>? merchantAliases,
    Map<String, String>? accountAliases,
    Map<String, String>? phraseTypes,
    Map<String, String>? phraseCategories,
  })  : merchantAliases = merchantAliases ?? {},
        accountAliases = accountAliases ?? {},
        phraseTypes = phraseTypes ?? {},
        phraseCategories = phraseCategories ?? {};

  static Future<VoiceMemory> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return VoiceMemory();
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return VoiceMemory(
        merchantAliases: Map<String, String>.from(map['merchantAliases'] as Map? ?? const {}),
        accountAliases: Map<String, String>.from(map['accountAliases'] as Map? ?? const {}),
        phraseTypes: Map<String, String>.from(map['phraseTypes'] as Map? ?? const {}),
        phraseCategories: Map<String, String>.from(map['phraseCategories'] as Map? ?? const {}),
      );
    } catch (_) {
      return VoiceMemory();
    }
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode({
          'merchantAliases': merchantAliases,
          'accountAliases': accountAliases,
          'phraseTypes': phraseTypes,
          'phraseCategories': phraseCategories,
        }),
      );
    } catch (_) {}
  }

  Future<void> learnMerchant(String spoken, String brandId) async {
    final k = VoiceParser.normalize(spoken);
    if (k.length < 3) return;
    merchantAliases[k] = brandId;
    await save();
  }

  Future<void> learnAccount(String spoken, String accountId) async {
    final k = VoiceParser.normalize(spoken);
    if (k.length < 3) return;
    accountAliases[k] = accountId;
    await save();
  }

  Future<void> learnIntent(String keyPhrase, TxType type, {String? categoryId}) async {
    final k = VoiceParser.normalize(keyPhrase);
    if (k.length < 3) return;
    phraseTypes[k] = type == TxType.income ? 'income' : 'expense';
    if (categoryId != null) phraseCategories[k] = categoryId;
    await save();
  }
}

/// One parsed movement from a dictated phrase, including inline clarification flags.
class ParsedVoiceItem {
  TxType type;
  double amount;
  Account account;
  String categoryId;
  String categoryName;
  String? merchantId;
  String title;
  final String raw;
  bool selected;

  // Clarification flags ("¿Te referiste a esto?")
  String? fuzzyMerchantSpoken; // e.g. "farmató" -> Farmatodo
  String? fuzzyAccountSpoken; // e.g. "manesco" -> Banesco
  bool needsTypeClarification; // e.g. "13500 deuda" or "13250 pago mercantil"
  bool needsAccountClarification; // e.g. no account/currency mentioned, or small amount on VES
  String? intentKeyPhrase; // keyword to remember if user clarifies type (e.g. "deuda")

  ParsedVoiceItem({
    required this.type,
    required this.amount,
    required this.account,
    required this.categoryId,
    required this.categoryName,
    this.merchantId,
    required this.title,
    required this.raw,
    this.selected = true,
    this.fuzzyMerchantSpoken,
    this.fuzzyAccountSpoken,
    this.needsTypeClarification = false,
    this.needsAccountClarification = false,
    this.intentKeyPhrase,
  });

  bool get hasDoubt =>
      fuzzyMerchantSpoken != null ||
      fuzzyAccountSpoken != null ||
      needsTypeClarification ||
      needsAccountClarification;
}

class VoiceParser {
  static final _numberRe = RegExp(
    r'(\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)',
  );

  // Venezuelan Spanish phonetic slips -> BrandCatalog merchant ID
  static const Map<String, String> _phoneticMerchants = {
    'farmato': 'farmatodo',
    'farmatod': 'farmatodo',
    'farmatodos': 'farmatodo',
    'farmatolo': 'farmatodo',
    'farmahoro': 'farmahorro',
    'farma ahorro': 'farmahorro',
    'lokatel': 'locatel',
    'locater': 'locatel',
    'exelsior': 'gama',
    'excelsior': 'gama',
    'gama': 'gama',
    'plazas': 'elplazas',
    'plaza': 'elplazas',
    'macro': 'makro',
    'madeirense': 'central',
    'traqui': 'traki',
    'arturo': 'arturos',
    'arturos': 'arturos',
    'macdonalds': 'mcdonalds',
    'mcdonald': 'mcdonalds',
    'raideri': 'ridery',
    'yumi': 'yummy',
    'pedidos ya': 'pedidosya',
    'netflis': 'netflix',
    'espotifai': 'spotify',
    'canteve': 'cantv',
    'movistal': 'movistar',
    'dijitel': 'digitel',
    'simple tv': 'simpletv',
  };

  // Venezuelan Spanish phonetic slips -> canonical bank / payment keyword
  static const Map<String, String> _phoneticAccounts = {
    'manesco': 'banesco',
    'vanesco': 'banesco',
    'panesco': 'banesco',
    'banesko': 'banesco',
    'banesc': 'banesco',
    'mercanti': 'mercantil',
    'mercantile': 'mercantil',
    'provinsial': 'provincial',
    'banca amiga': 'bancamiga',
    'bancamigas': 'bancamiga',
    'bamplus': 'banplus',
    'cel': 'zelle',
    'cl': 'zelle',
    'sele': 'zelle',
    'cele': 'zelle',
    'selle': 'zelle',
    'zele': 'zelle',
    'finans': 'binance',
    'binans': 'binance',
    'vainans': 'binance',
    'binanse': 'binance',
    'peipal': 'paypal',
    'paipal': 'paypal',
    'sinli': 'zinli',
    'wali': 'wally',
    'cachea': 'cashea',
    'casilla': 'cashea',
    'crecer': 'krece',
    'crece': 'krece',
    'ubi': 'ubii',
  };

  static const _stopWords = {
    'gasto', 'gastos', 'gaste', 'pago', 'pague', 'pagos', 'compre', 'compra',
    'de', 'en', 'con', 'por', 'para', 'del', 'los', 'las', 'una', 'uno', 'unos',
    'mis', 'que', 'mas', 'otro', 'otra', 'cliente', 'clientes', 'deuda', 'deudas',
    'ingreso', 'ingresos', 'efectivo', 'bolivares', 'bolivar', 'dolares', 'dolar',
    'transferencia', 'movil', 'cuenta', 'banco',
  };

  /// Strips diacritics and lowercases for reliable Spanish matching.
  static String normalize(String s) {
    return s
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^\w\s\$.,]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Parses Venezuelan numbers: "5000", "5,000", "5.000", "5.000,50", "7,99", "12.50".
  static double? parseAmount(String rawToken) {
    var s = rawToken.trim();
    if (s.isEmpty) return null;
    final hasComma = s.contains(',');
    final hasDot = s.contains('.');
    if (hasComma && hasDot) {
      if (s.lastIndexOf(',') > s.lastIndexOf('.')) {
        s = s.replaceAll('.', '').replaceAll(',', '.');
      } else {
        s = s.replaceAll(',', '');
      }
    } else if (hasComma) {
      final parts = s.split(',');
      if (parts.length == 2 && parts[1].length == 3 && parts[0].isNotEmpty) {
        s = s.replaceAll(',', '');
      } else {
        s = s.replaceAll(',', '.');
      }
    } else if (hasDot) {
      final parts = s.split('.');
      if (parts.length == 2 && parts[1].length == 3 && parts[0].isNotEmpty) {
        s = s.replaceAll('.', '');
      }
    }
    final val = double.tryParse(s);
    return (val != null && val > 0) ? val : null;
  }

  /// Splits a dictated transcript into movement clauses, respecting TinyASR periods (`. `)
  /// and automatically merging orphan numbers ("50. Pago cliente manesco." -> "50 Pago cliente manesco").
  static List<String> splitClauses(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return const [];

    // 1. Primary split on sentence periods (`. `), semicolons, newlines, commas/connectors before numbers or verbs.
    final rawParts = cleaned
        .split(
          RegExp(
            r'\.\s+'
            r'|\s*[;\n]+\s*'
            r'|\s*,\s*(?=(?:y\s+|también\s+|tambien\s+|además\s+|ademas\s+|luego\s+|después\s+|despues\s+)?(?:gast|pag|compr|entr|cobr|recib|me\s+entr|me\s+pag|transfer|envi|saqu|abon|deposit|otro\s+ingres|\$|\d))'
            r'|\s+(?:y|además|ademas|también|tambien|luego|después|despues)\s+(?=(?:gast|pag|compr|entr|cobr|recib|me\s+entr|me\s+pag|otro\s+ingres|\$|\d))',
            caseSensitive: false,
          ),
        )
        .map((s) => s.replaceAll(RegExp(r'[\.\s]+$'), '').trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // 2. Secondary split: if a single part still has multiple separate amounts
    //    (e.g. "3500 gastos farmatodo 10500 pago cliente"), split before the 2nd+ amount.
    final expanded = <String>[];
    for (final part in rawParts) {
      final matches = _numberRe.allMatches(part).toList();
      if (matches.length <= 1) {
        expanded.add(part);
      } else {
        var lastCut = 0;
        for (var i = 1; i < matches.length; i++) {
          final m = matches[i];
          final before = part.substring(lastCut, m.start).trim();
          // Only cut if there is at least one descriptive word between the two numbers
          if (RegExp(r'[a-záéíóúñ]{3,}', caseSensitive: false).hasMatch(before)) {
            expanded.add(before);
            lastCut = m.start;
          }
        }
        final tail = part.substring(lastCut).trim();
        if (tail.isNotEmpty) expanded.add(tail);
      }
    }

    // 3. Merge orphan number-only clauses with the adjacent text-only clause!
    //    Example: ["50", "Pago cliente manesco"] -> ["50 Pago cliente manesco"]
    final merged = <String>[];
    var i = 0;
    while (i < expanded.length) {
      final cur = expanded[i];
      final curHasNum = _numberRe.hasMatch(cur);
      final curHasWords = _hasDescriptiveWords(cur);

      if (curHasNum && !curHasWords && i + 1 < expanded.length) {
        final next = expanded[i + 1];
        if (!_numberRe.hasMatch(next)) {
          merged.add('$cur $next');
          i += 2;
          continue;
        }
      }
      if (!curHasNum && curHasWords && i + 1 < expanded.length) {
        final next = expanded[i + 1];
        if (_numberRe.hasMatch(next) && !_hasDescriptiveWords(next)) {
          merged.add('$cur $next');
          i += 2;
          continue;
        }
      }
      if (!curHasNum && curHasWords && merged.isNotEmpty) {
        final prev = merged.last;
        if (_numberRe.hasMatch(prev) && !_hasDescriptiveWords(prev)) {
          merged[merged.length - 1] = '$prev $cur';
          i += 1;
          continue;
        }
      }
      merged.add(cur);
      i += 1;
    }

    return merged.isNotEmpty ? merged : [cleaned];
  }

  static bool _hasDescriptiveWords(String s) {
    final stripped = normalize(s)
        .replaceAll(_numberRe, '')
        .replaceAll(RegExp(r'\b(bs|ves|usd|usdt|eur|dolar|dolares|bolivar|bolivares)\b'), '')
        .replaceAll(RegExp(r'[\$\s.,]+'), '');
    return stripped.length >= 2;
  }

  /// Parses an entire dictated phrase into 1 or more [ParsedVoiceItem]s.
  static List<ParsedVoiceItem> parsePhrase(
    String phrase, {
    required List<Account> accounts,
    required List<FinanceCategory> categories,
    required List<MoneyTransaction> history,
    VoiceMemory? memory,
  }) {
    if (accounts.isEmpty || categories.isEmpty) return const [];
    final clauses = splitClauses(phrase);
    final results = <ParsedVoiceItem>[];
    for (final clause in clauses) {
      final item = _parseSingleClause(
        clause,
        accounts: accounts,
        categories: categories,
        history: history,
        memory: memory ?? VoiceMemory(),
      );
      if (item != null) results.add(item);
    }
    return results;
  }

  static ParsedVoiceItem? _parseSingleClause(
    String input, {
    required List<Account> accounts,
    required List<FinanceCategory> categories,
    required List<MoneyTransaction> history,
    required VoiceMemory memory,
  }) {
    final numMatch = _numberRe.firstMatch(input);
    if (numMatch == null) return null;
    final amt = parseAmount(numMatch.group(1)!);
    if (amt == null) return null;

    final norm = normalize(input);
    final tokens = norm
        .split(' ')
        .map((t) => t.replaceAll(RegExp(r'[^a-z0-9]'), ''))
        .where((t) => t.isNotEmpty)
        .toList();

    // 1. Detect merchant (exact -> learned memory -> phonetic -> Levenshtein fuzzy)
    String? merchantId;
    String? fuzzyMerchantSpoken;

    final exactBrand = BrandCatalog.matchByName(input);
    if (exactBrand != null &&
        exactBrand.group != 've' &&
        exactBrand.group != 'pay' &&
        exactBrand.group != 'credit') {
      merchantId = exactBrand.id;
    }

    if (merchantId == null) {
      // Check user's learned merchant aliases first (no doubt needed!)
      for (final tok in tokens) {
        final learned = memory.merchantAliases[tok];
        if (learned != null) {
          merchantId = learned;
          break;
        }
      }
    }

    if (merchantId == null) {
      // Check Venezuelan phonetic merchant aliases
      for (final entry in _phoneticMerchants.entries) {
        if (tokens.contains(entry.key) || norm.contains(entry.key)) {
          merchantId = entry.value;
          fuzzyMerchantSpoken = _findOriginalToken(input, entry.key);
          break;
        }
      }
    }

    if (merchantId == null) {
      // Levenshtein fuzzy match against BrandCatalog merchants (tokens >= 5 chars)
      final merchants = BrandCatalog.merchants;
      var bestDist = 3;
      BrandEntry? bestBrand;
      String? bestSpoken;
      for (final tok in tokens) {
        if (tok.length < 5 || _stopWords.contains(tok) || _numberRe.hasMatch(tok)) continue;
        for (final b in merchants) {
          final bNorm = normalize(b.name).split(' ').first;
          if (bNorm.length < 5) continue;
          final d = _levenshtein(tok, bNorm);
          final maxLen = tok.length > bNorm.length ? tok.length : bNorm.length;
          final sim = 1.0 - (d / maxLen);
          if (d <= 2 && sim >= 0.68 && d < bestDist) {
            bestDist = d;
            bestBrand = b;
            bestSpoken = _findOriginalToken(input, tok);
          }
        }
      }
      if (bestBrand != null) {
        merchantId = bestBrand.id;
        fuzzyMerchantSpoken = bestSpoken;
      }
    }

    // 2. Detect account & currency (exact -> learned -> phonetic -> fuzzy -> explicit currency -> heuristic)
    Account account = accounts.first;
    var matchedExplicitAccount = false;
    var matchedExplicitCurrency = false;
    String? fuzzyAccountSpoken;

    for (final a in accounts) {
      final aNorm = normalize(a.name);
      if (aNorm.length >= 3 && norm.contains(aNorm)) {
        account = a;
        matchedExplicitAccount = true;
        break;
      }
    }

    if (!matchedExplicitAccount) {
      for (final tok in tokens) {
        final learnedId = memory.accountAliases[tok];
        if (learnedId != null) {
          final found = accounts.where((a) => a.id == learnedId).firstOrNull;
          if (found != null) {
            account = found;
            matchedExplicitAccount = true;
            break;
          }
        }
      }
    }

    if (!matchedExplicitAccount) {
      for (final entry in _phoneticAccounts.entries) {
        if (tokens.contains(entry.key) || (entry.key.contains(' ') && norm.contains(entry.key))) {
          final target = entry.value;
          final found = accounts.where((a) => normalize(a.name).contains(target)).firstOrNull;
          if (found != null) {
            account = found;
            matchedExplicitAccount = true;
            fuzzyAccountSpoken = _findOriginalToken(input, entry.key);
            break;
          }
        }
      }
    }

    if (!matchedExplicitAccount) {
      var bestDist = 3;
      Account? bestAcc;
      String? bestSpoken;
      for (final tok in tokens) {
        if (tok.length < 5 || _stopWords.contains(tok) || _numberRe.hasMatch(tok)) continue;
        for (final a in accounts) {
          final aWord = normalize(a.name).split(' ').first;
          if (aWord.length < 5) continue;
          final d = _levenshtein(tok, aWord);
          final maxLen = tok.length > aWord.length ? tok.length : aWord.length;
          final sim = 1.0 - (d / maxLen);
          if (d <= 2 && sim >= 0.68 && d < bestDist) {
            bestDist = d;
            bestAcc = a;
            bestSpoken = _findOriginalToken(input, tok);
          }
        }
      }
      if (bestAcc != null) {
        account = bestAcc;
        matchedExplicitAccount = true;
        fuzzyAccountSpoken = bestSpoken;
      }
    }

    if (!matchedExplicitAccount) {
      if (norm.contains('bolivar') || RegExp(r'\bbs\b').hasMatch(norm)) {
        matchedExplicitCurrency = true;
        account = accounts.firstWhere(
          (a) => a.currency == CurrencyCode.ves,
          orElse: () => account,
        );
      } else if (norm.contains('usdt') || norm.contains('binance')) {
        matchedExplicitCurrency = true;
        account = accounts.firstWhere(
          (a) => a.currency == CurrencyCode.usdt,
          orElse: () => account,
        );
      } else if (norm.contains('dolar') || norm.contains('usd') || input.contains('\$')) {
        matchedExplicitCurrency = true;
        account = accounts.firstWhere(
          (a) => a.currency == CurrencyCode.usd,
          orElse: () => account,
        );
      } else {
        // Smart Venezuelan heuristic when no currency/account was said:
        // Small amounts (<= 200) are often USD; larger amounts (> 200) are usually VES.
        if (amt <= 200) {
          account = accounts.firstWhere(
            (a) => a.currency == CurrencyCode.usd || a.currency == CurrencyCode.usdt,
            orElse: () => account,
          );
        } else {
          account = accounts.firstWhere(
            (a) => a.currency == CurrencyCode.ves,
            orElse: () => account,
          );
        }
      }
    }

    // Account/currency doubt: if neither account nor currency was specified, OR small amount on VES
    // without explicitly saying "bs"/"bolívares".
    final needsAccountClarification = (!matchedExplicitAccount && !matchedExplicitCurrency) ||
        (amt <= 200 && account.currency == CurrencyCode.ves && !matchedExplicitCurrency);

    // 3. Detect Income vs Expense + Ambiguity ("¿Fue gasto o ingreso?")
    final hasStrongIncome = norm.contains('pago cliente') ||
        norm.contains('pago de cliente') ||
        norm.contains('pago del cliente') ||
        norm.contains('entraron') ||
        norm.contains('entro') ||
        norm.contains('cobre') ||
        norm.contains('recibi') ||
        norm.contains('ingres') ||
        norm.contains('sueldo') ||
        norm.contains('quincena') ||
        norm.contains('nomina') ||
        norm.contains('me pag') ||
        norm.contains('pagaron') ||
        norm.contains('depositaron') ||
        norm.contains('abonaron') ||
        norm.contains('freelance') ||
        norm.contains('remesa') ||
        norm.contains('venta');

    final hasStrongExpense = norm.contains('gast') ||
        norm.contains('pague') ||
        norm.contains('compr') ||
        norm.contains('consum') ||
        norm.contains('costo');

    final hasAmbiguousWord = norm.contains('deuda') ||
        norm.contains('prestamo') ||
        norm.contains('cuota') ||
        (norm.contains('pago') && !hasStrongIncome && !hasStrongExpense);

    String? intentKeyPhrase;
    if (norm.contains('deuda')) {
      intentKeyPhrase = 'deuda';
    } else if (norm.contains('prestamo')) {
      intentKeyPhrase = 'prestamo';
    } else if (norm.contains('pago cliente')) {
      intentKeyPhrase = 'pago cliente';
    } else if (norm.contains('pago')) {
      intentKeyPhrase = 'pago ${normalize(account.name)}';
    }

    TxType type;
    var needsTypeClarification = false;

    final learnedType = intentKeyPhrase != null ? memory.phraseTypes[intentKeyPhrase] : null;
    if (learnedType != null) {
      type = learnedType == 'income' ? TxType.income : TxType.expense;
    } else if (hasStrongIncome) {
      type = TxType.income;
    } else if (hasStrongExpense) {
      type = TxType.expense;
    } else if (hasAmbiguousWord) {
      type = TxType.expense;
      needsTypeClarification = true;
    } else if (merchantId != null) {
      type = TxType.expense;
    } else {
      type = TxType.expense;
      needsTypeClarification = true;
    }

    // 4. Category
    final isIncome = type == TxType.income;
    final learnedCat = intentKeyPhrase != null ? memory.phraseCategories[intentKeyPhrase] : null;
    final suggestedCatId = learnedCat ??
        SmartCategorizer.suggestCategory(
          text: input,
          type: type,
          categories: categories,
          history: history,
          merchantId: merchantId,
        );

    final cat = categories.firstWhere(
      (c) => c.id == suggestedCatId && c.isIncome == isIncome,
      orElse: () => categories.firstWhere(
        (c) => c.isIncome == isIncome && c.id != 'cat_transfer',
        orElse: () => categories.first,
      ),
    );

    // 5. Clean human-readable title
    final matchedBrand = merchantId != null ? BrandCatalog.findById(merchantId) : null;
    String title;
    if (matchedBrand != null) {
      title = matchedBrand.name;
    } else if (norm.contains('pago cliente')) {
      title = 'Pago cliente';
    } else if (norm.contains('deuda')) {
      title = 'Deuda';
    } else if (norm.contains('prestamo')) {
      title = 'Préstamo';
    } else {
      title = _extractCleanTitle(input, account.name, cat.name);
    }

    return ParsedVoiceItem(
      type: type,
      amount: amt,
      account: account,
      categoryId: cat.id,
      categoryName: cat.name,
      merchantId: merchantId,
      title: title,
      raw: input,
      fuzzyMerchantSpoken: fuzzyMerchantSpoken,
      fuzzyAccountSpoken: fuzzyAccountSpoken,
      needsTypeClarification: needsTypeClarification,
      needsAccountClarification: needsAccountClarification,
      intentKeyPhrase: intentKeyPhrase,
    );
  }

  static String _extractCleanTitle(String input, String accountName, String fallback) {
    final accNorm = normalize(accountName);
    final words = input
        .replaceAll(_numberRe, '')
        .replaceAll(RegExp(r'[\$.,;]'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) {
          final n = normalize(w);
          if (n.length < 2) return false;
          if (n == accNorm || accNorm.contains(n)) return false;
          if (const {'bs', 'ves', 'usd', 'usdt', 'dolar', 'dolares', 'bolivar', 'bolivares', 'en', 'de', 'con', 'por', 'el', 'la', 'los', 'las', 'un', 'una', 'gaste', 'gasto', 'gastos', 'pague'}.contains(n)) {
            return false;
          }
          return true;
        })
        .toList();
    if (words.isEmpty) return fallback;
    final joined = words.take(3).join(' ');
    return '${joined[0].toUpperCase()}${joined.substring(1)}';
  }

  static String _findOriginalToken(String input, String normTarget) {
    for (final w in input.split(RegExp(r'[\s.,;]+'))) {
      if (normalize(w) == normTarget) return w;
    }
    return normTarget;
  }

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (j) => j);
    var curr = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        curr[j] = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[b.length];
  }
}
