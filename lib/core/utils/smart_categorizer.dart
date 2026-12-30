import '../../data/models/category.dart';
import '../../data/models/enums.dart';
import '../../data/models/transaction.dart';
import '../constants/brand_catalog.dart';

/// Free, offline smart categorizer:
/// 1) Learns from the user's own past transactions (word & merchant frequency).
/// 2) Falls back to rich Venezuelan Spanish keyword & merchant rules.
class SmartCategorizer {
  static const Map<String, List<String>> _rules = {
    'cat_market': [
      'mercado', 'super', 'automercado', 'plaza', 'gama', 'central', 'madeirense',
      'forum', 'makro', 'bio', 'garzon', 'garzón', 'kromi', 'superfresh',
      'luvebras', 'unicasa', 'rio', 'río', 'bodegon', 'bodegón', 'charcuteria',
      'charcutería', 'carniceria', 'carnicería', 'verdureria', 'verdulería',
      'panaderia', 'panadería', 'harina', 'pollo', 'carne', 'huevos', 'queso',
      'arroz', 'pasta', 'leche', 'cafe', 'café', 'aceite', 'frutas',
    ],
    'cat_food': [
      'comida', 'almuerzo', 'cena', 'desayuno', 'arepa', 'empanada', 'hamburguesa',
      'pizza', 'sushi', 'restaurante', 'delivery', 'yummy', 'pedidosya', 'helado',
      'postre', 'pastel', 'torta', 'jugo', 'refresco', 'snack', 'perro caliente',
      'shawarma', 'pepito', 'parrilla', 'mcdonald', 'kfc', 'arturo', 'subway',
    ],
    'cat_transport': [
      'transporte', 'gasolina', 'combustible', 'uber', 'ridery', 'taxi', 'mototaxi',
      'bus', 'metro', 'pasaje', 'peaje', 'estacionamiento', 'caucho', 'aceite carro',
      'mecanico', 'mecánico', 'bateria', 'batería', 'lavado', 'taller', 'flete',
    ],
    'cat_health': [
      'salud', 'farmacia', 'farmatodo', 'farmahorro', 'farmabien', 'redvital',
      'locatel', 'medicina', 'pastilla', 'vitamina', 'consulta', 'medico', 'médico',
      'doctor', 'odontologo', 'odontólogo', 'dentista', 'clinica', 'clínica',
      'laboratorio', 'examen', 'lentes', 'optica', 'óptica', 'seguro medico',
    ],
    'cat_home': [
      'hogar', 'alquiler', 'condominio', 'casa', 'apartamento', 'ferreteria',
      'ferretería', 'epa', 'limpieza', 'detergente', 'gas', 'bombona', 'mueble',
      'electrodomestico', 'electrodoméstico', 'daka', 'multimax', 'ivoo',
      'soytechno', 'reparacion', 'reparación', 'pintura', 'plomero',
    ],
    'cat_services': [
      'servicio', 'luz', 'corpoelec', 'agua', 'hidrocapital', 'aseo', 'netflix',
      'spotify', 'youtube', 'disney', 'max', 'hbo', 'prime', 'icloud', 'apple',
      'google one', 'chatgpt', 'openai', 'crunchyroll', 'paramount', 'canva',
      'notion', 'figma', 'dropbox', 'twitch', 'discord', 'telegram', 'suscripcion',
      'suscripción', 'plan', 'mensualidad',
    ],
    'cat_internet': [
      'internet', 'wifi', 'fibra', 'fibex', 'inter', 'thundernet', 'netcom',
      'vnet', 'netuno', 'cantv', 'aba', 'digitel', 'movistar', 'movilnet',
      'simpletv', 'saldo', 'recarga', 'datos', 'linea', 'línea', 'movil', 'móvil',
    ],
    'cat_fun': [
      'salida', 'cine', 'rumba', 'concierto', 'bar', 'cerveza', 'licor', 'viaje',
      'playa', 'hotel', 'posada', 'paseo', 'juego', 'steam', 'playstation',
      'psn', 'xbox', 'nintendo', 'regalo', 'cumpleaños', 'entretenimiento', 'ocio',
    ],
    'cat_clothes': [
      'ropa', 'zapato', 'zapatos', 'franela', 'pantalon', 'pantalón', 'vestido',
      'traki', 'bershka', 'zara', 'shein', 'amazon', 'tienda', 'moda', 'accesorio',
      'perfume', 'barberia', 'barbería', 'peluqueria', 'peluquería', 'salon',
    ],
    'cat_edu': [
      'educacion', 'educación', 'curso', 'universidad', 'colegio', 'libro',
      'cuaderno', 'clases', 'academia', 'ingles', 'inglés', 'duolingo', 'udemy',
      'platzi', 'inscripcion', 'inscripción', 'mensualidad colegio',
    ],
    'cat_cashea': [
      'cuota', 'cuotas', 'cashea', 'krece', 'ubii', 'inicial', 'financiamiento',
    ],
    'cat_salary': [
      'sueldo', 'quincena', 'salario', 'nomina', 'nómina', 'bono', 'cestaticket',
      'utilidades', 'aguinaldo', 'pago mensual',
    ],
    'cat_freelance': [
      'freelance', 'cliente', 'proyecto', 'diseño', 'diseno', 'codigo', 'código',
      'consultoria', 'consultoría', 'honorario', 'servicio prestado', 'factura',
      'comision', 'comisión', 'trabajo extra', 'upwork', 'fiverr',
    ],
    'cat_remittance': [
      'remesa', 'apoyo', 'familia', 'envio', 'envío', 'ayuda', 'mesada',
    ],
    'cat_other_in': [
      'venta', 'reembolso', 'devolucion', 'devolución', 'propina', 'premio',
      'interes', 'interés', 'dividendo', 'cobro',
    ],
  };

  /// Suggests the best category ID for [text] given user history and available categories.
  /// Returns null if confidence is too low.
  static String? suggestCategory({
    required String text,
    required TxType type,
    required List<FinanceCategory> categories,
    required List<MoneyTransaction> history,
    String? merchantId,
  }) {
    final lower = text.trim().toLowerCase();
    final isIncome = type == TxType.income;
    final validIds = {
      for (final c in categories)
        if (c.isIncome == isIncome && c.id != 'cat_transfer') c.id,
    };
    if (validIds.isEmpty) return null;

    // 1. Check merchant match first (most reliable for Venezuelan chains/apps).
    final merchant = merchantId != null
        ? BrandCatalog.findById(merchantId)
        : BrandCatalog.matchByName(lower);
    if (merchant != null &&
        merchant.group != 've' &&
        merchant.group != 'pay' &&
        merchant.group != 'credit' &&
        merchant.cats.isNotEmpty) {
      final mapped = _slugToCatId(merchant.cats.first);
      if (validIds.contains(mapped)) return mapped;
    }

    // 2. Learn from user's own transaction history (exact or partial title match).
    if (lower.length >= 3) {
      final scores = <String, int>{};
      final words = lower
          .split(RegExp(r'[^a-záéíóúñ0-9]+'))
          .where((w) => w.length >= 3)
          .toSet();
      for (final tx in history) {
        if (!validIds.contains(tx.categoryId)) continue;
        final tLower = tx.title.toLowerCase();
        if (tLower == lower) {
          scores[tx.categoryId] = (scores[tx.categoryId] ?? 0) + 5;
        } else if (words.any((w) => tLower.contains(w))) {
          scores[tx.categoryId] = (scores[tx.categoryId] ?? 0) + 2;
        }
      }
      if (scores.isNotEmpty) {
        final best = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
        if (best.value >= 2) return best.key;
      }
    }

    // 3. Keyword rule matching (checks custom categories by name too!).
    if (lower.length >= 3) {
      for (final c in categories) {
        if (!validIds.contains(c.id)) continue;
        final cname = c.name.toLowerCase();
        if (cname.length >= 3 && lower.contains(cname)) return c.id;
      }

      for (final entry in _rules.entries) {
        if (!validIds.contains(entry.key)) continue;
        for (final kw in entry.value) {
          if (lower.contains(kw)) return entry.key;
        }
      }
    }

    return null;
  }

  static String _slugToCatId(String slug) => switch (slug) {
        'mercado' => 'cat_market',
        'comida' => 'cat_food',
        'transporte' => 'cat_transport',
        'salud' => 'cat_health',
        'hogar' => 'cat_home',
        'servicios' => 'cat_services',
        'internet' => 'cat_internet',
        'salidas' => 'cat_fun',
        'ropa' => 'cat_clothes',
        'educacion' => 'cat_edu',
        'cuotas' => 'cat_cashea',
        _ => 'cat_$slug',
      };
}
