import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/account.dart';
import '../../data/models/category.dart';
import '../../data/models/enums.dart';
import '../../data/models/transaction.dart';
import 'security_service.dart';

class BackupService {
  static const _uuid = Uuid();

  /// Export transactions to CSV (Excel-compatible UTF-8 with BOM).
  static String transactionsToCsv({
    required List<MoneyTransaction> transactions,
    required List<Account> accounts,
    required List<FinanceCategory> categories,
  }) {
    final accMap = {for (final a in accounts) a.id: a.name};
    final catMap = {for (final c in categories) c.id: c.name};

    final rows = <List<dynamic>>[
      [
        'Fecha',
        'Tipo',
        'Título',
        'Cuenta',
        'Categoría',
        'Monto',
        'Moneda',
        'Comisión',
        'IGTF',
        'Fuente Tasa',
        'Tasa (Bs)',
        'Nota',
      ],
      ...transactions.map((t) => [
            t.date.toIso8601String(),
            t.type.label,
            t.title,
            accMap[t.accountId] ?? t.accountId,
            catMap[t.categoryId] ?? t.categoryId,
            t.amount.toStringAsFixed(2),
            t.currency.code,
            t.feeAmount.toStringAsFixed(2),
            t.igtfAmount.toStringAsFixed(2),
            t.rateSource.shortLabel,
            t.rateUsed.toStringAsFixed(4),
            t.note,
          ]),
    ];
    return '\uFEFF${csv.encode(rows)}';
  }

  /// Import generic CSV exports into Easy Pocket transactions.
  static List<MoneyTransaction> parseCsvTransactions({
    required String rawCsv,
    required String fallbackAccountId,
    required String fallbackCategoryId,
    required double fallbackRate,
  }) {
    final cleaned = rawCsv.replaceFirst('\uFEFF', '');
    final rows = csv.decode(cleaned);
    if (rows.length < 2) return const [];

    final header = rows.first
        .map((e) => e.toString().trim().toLowerCase())
        .toList();

    int col(List<String> names) {
      for (final n in names) {
        final idx = header.indexWhere((h) => h.contains(n));
        if (idx >= 0) return idx;
      }
      return -1;
    }

    final dateCol = col(['fecha', 'date']);
    final titleCol = col(['título', 'titulo', 'note', 'payee', 'descrip']);
    final amtCol = col(['monto', 'amount']);
    final curCol = col(['moneda', 'currency']);
    final typeCol = col(['tipo', 'type']);
    final rateCol = col(['tasa', 'rate']);

    final imported = <MoneyTransaction>[];
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty || amtCol < 0 || amtCol >= row.length) continue;
      final amtRaw = row[amtCol].toString().trim().replaceAll(',', '.');
      final parsedAmt = double.tryParse(amtRaw);
      if (parsedAmt == null || parsedAmt == 0) continue;

      final typeStr =
          typeCol >= 0 && typeCol < row.length ? row[typeCol].toString().toLowerCase() : '';
      final isIncome = parsedAmt > 0 && typeStr.contains('ingres') ||
          typeStr.contains('income') ||
          (amtCol >= 0 && typeStr.isEmpty && parsedAmt > 0 && header[amtCol].contains('amount'));

      final dateStr =
          dateCol >= 0 && dateCol < row.length ? row[dateCol].toString().trim() : '';
      final date = DateTime.tryParse(dateStr) ?? DateTime.now();

      final title = titleCol >= 0 && titleCol < row.length
          ? row[titleCol].toString().trim()
          : 'Importado CSV';
      final curStr = curCol >= 0 && curCol < row.length
          ? row[curCol].toString().trim()
          : 'USD';
      final rateVal = rateCol >= 0 && rateCol < row.length
          ? double.tryParse(row[rateCol].toString().replaceAll(',', '.')) ??
              fallbackRate
          : fallbackRate;

      imported.add(
        MoneyTransaction(
          id: _uuid.v4(),
          type: isIncome ? TxType.income : TxType.expense,
          title: title.isEmpty ? 'Importado CSV' : title,
          accountId: fallbackAccountId,
          categoryId: fallbackCategoryId,
          amount: parsedAmt.abs(),
          currency: CurrencyCode.fromString(curStr),
          rateSource: RateSource.bcvUsd,
          rateUsed: rateVal > 0 ? rateVal : fallbackRate,
          date: date,
        ),
      );
    }
    return imported;
  }

  /// Cross-platform share without direct `dart:io` imports (works cleanly on Android, iOS & Web).
  static Future<void> shareTextFile({
    required String filename,
    required String content,
    required String subject,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    final mime = filename.endsWith('.csv') ? 'text/csv' : 'text/plain';
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, name: filename, mimeType: mime)],
          subject: subject,
        ),
      );
    } catch (_) {
      if (kIsWeb) {
        await Clipboard.setData(ClipboardData(text: content));
      } else {
        rethrow;
      }
    }
  }

  static Future<void> shareEncryptedBackup({
    required String plainJson,
    required String passphrase,
  }) async {
    final encrypted = SecurityService.encryptWithPassphrase(plainJson, passphrase);
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    await shareTextFile(
      filename: 'easy_pocket_backup_$stamp.epb',
      content: encrypted,
      subject: 'Respaldo Easy Pocket ($stamp)',
    );
  }
}
