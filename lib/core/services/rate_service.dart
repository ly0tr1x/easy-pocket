import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../data/models/exchange_rate.dart';
import '../constants/venezuela_presets.dart';

class RateFetchResult {
  final RateSnapshot snapshot;
  final List<RateHistoryPoint> history;
  final String message;

  const RateFetchResult({
    required this.snapshot,
    required this.history,
    required this.message,
  });
}

/// Zero-cost exchange rate fetcher using public CDN JSON endpoints:
/// 1) Optional custom static JSON (e.g. GitHub Pages/Actions `docs/rates.json`)
/// 2) Fallback: open-source `ve.dolarapi.com` (BCV USD, paralelo, BCV EUR)
class RateService {
  final http.Client _client;

  RateService({http.Client? client}) : _client = client ?? http.Client();

  Future<RateFetchResult> fetchLatest({
    required RateSnapshot current,
    required List<RateHistoryPoint> currentHistory,
    String? customJsonUrl,
  }) async {
    final sources = <String>[];
    var bcvUsd = current.bcvUsd;
    var bcvEur = current.bcvEur;
    var usdtP2p = current.usdtP2p;
    final history = List<RateHistoryPoint>.from(currentHistory);

    // 1. Try custom static JSON feed if configured.
    if (customJsonUrl != null && customJsonUrl.trim().isNotEmpty) {
      try {
        final resp = await _client
            .get(Uri.parse(customJsonUrl.trim()))
            .timeout(const Duration(seconds: 10));
        if (resp.statusCode == 200) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final rates = (data['rates'] as Map<String, dynamic>?) ?? data;
          bcvUsd = _num(rates['bcv_usd']) ?? bcvUsd;
          bcvEur = _num(rates['bcv_eur']) ?? bcvEur;
          usdtP2p = _num(rates['usdt_p2p']) ??
              _num(rates['parallel_usd']) ??
              usdtP2p;
          final rawHist = data['history'] as List<dynamic>?;
          if (rawHist != null && rawHist.isNotEmpty) {
            history
              ..clear()
              ..addAll(
                rawHist.map(
                  (e) => RateHistoryPoint.fromJson(e as Map<String, dynamic>),
                ),
              );
          }
          sources.add('JSON estático');
        }
      } catch (_) {
        // Silently fall through to DolarApi.
      }
    }

    // 2. Fallback / primary public open-source API: ve.dolarapi.com.
    if (sources.isEmpty) {
      final dolaresResp = await _client
          .get(Uri.parse(VenezuelaPresets.defaultDolarApiUrl))
          .timeout(const Duration(seconds: 12));
      if (dolaresResp.statusCode != 200) {
        throw Exception('No se pudieron consultar las tasas (${dolaresResp.statusCode})');
      }
      final list = jsonDecode(dolaresResp.body) as List<dynamic>;
      for (final item in list) {
        final map = item as Map<String, dynamic>;
        final fuente = (map['fuente'] as String? ?? '').toLowerCase();
        final avg = _num(map['promedio']);
        if (avg == null || avg <= 0) continue;
        if (fuente == 'oficial') bcvUsd = avg;
        if (fuente == 'paralelo') usdtP2p = avg;
      }
      sources.add('DolarApi VE');

      try {
        final eurosResp = await _client
            .get(Uri.parse(VenezuelaPresets.defaultDolarApiEuroUrl))
            .timeout(const Duration(seconds: 8));
        if (eurosResp.statusCode == 200) {
          final eList = jsonDecode(eurosResp.body) as List<dynamic>;
          for (final item in eList) {
            final map = item as Map<String, dynamic>;
            final fuente = (map['fuente'] as String? ?? '').toLowerCase();
            final avg = _num(map['promedio']);
            if (fuente == 'oficial' && avg != null && avg > 0) {
              bcvEur = avg;
              break;
            }
          }
        }
      } catch (_) {
        bcvEur = double.parse((bcvUsd * 1.07).toStringAsFixed(2));
      }
    }

    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final todayPoint = RateHistoryPoint(
      date: today,
      bcvUsd: double.parse(bcvUsd.toStringAsFixed(2)),
      bcvEur: double.parse(bcvEur.toStringAsFixed(2)),
      usdtP2p: double.parse(usdtP2p.toStringAsFixed(2)),
    );
    if (history.isNotEmpty && history.last.date == today) {
      history[history.length - 1] = todayPoint;
    } else {
      history.add(todayPoint);
    }

    final snapshot = current.copyWith(
      bcvUsd: bcvUsd,
      bcvEur: bcvEur,
      usdtP2p: usdtP2p,
      updatedAt: now,
      sourceLabel: sources.join(' + '),
    );
    return RateFetchResult(
      snapshot: snapshot,
      history: history,
      message: 'Tasas actualizadas desde ${snapshot.sourceLabel}',
    );
  }

  static double? _num(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.replaceAll(',', '.'));
    return null;
  }
}
