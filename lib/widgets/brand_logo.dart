import 'package:flutter/material.dart';
import '../core/constants/brand_catalog.dart';

/// Displays an official bank, payment method, BNPL, or Venezuelan merchant logo
/// from bundled assets, falling back cleanly to a crisp monogram badge when needed.
class BrandLogo extends StatelessWidget {
  final String? brandId;
  final String? fallbackName;
  final double size;
  final double radius;

  const BrandLogo({
    super.key,
    this.brandId,
    this.fallbackName,
    this.size = 40,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final entry = BrandCatalog.findById(brandId) ??
        (fallbackName != null ? BrandCatalog.matchByName(fallbackName!) : null);

    if (entry == null) {
      final label = (fallbackName ?? '?').trim();
      final initials = label.isEmpty
          ? '?'
          : label.substring(0, label.length >= 2 ? 2 : 1).toUpperCase();
      return _monogram(initials, const Color(0xFF27272F), Colors.white);
    }

    final assetPath = entry.assetPath;
    if (assetPath == null) {
      return _monogram(entry.badge, entry.bg, entry.fg);
    }

    if (entry.isMonoIcon) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: entry.bg,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        padding: EdgeInsets.all(size * 0.2),
        child: Image.asset(
          assetPath,
          color: entry.fg,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => _textOnly(entry.badge, entry.fg),
        ),
      );
    }

    // Real favicon / app icon rendered cleanly on crisp white squircle so dark logos stay legible
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
      ),
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(size * 0.1),
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _monogram(entry.badge, entry.bg, entry.fg),
      ),
    );
  }

  Widget _monogram(String text, Color bg, Color fg) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: _textOnly(text, fg),
    );
  }

  Widget _textOnly(String text, Color fg) {
    final fontSize = text.length >= 4
        ? size * 0.23
        : text.length == 3
            ? size * 0.28
            : size * 0.36;
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.clip,
      style: TextStyle(
        color: fg,
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
    );
  }
}

/// Easy Pocket signature violet squircle app mark (matching splash & README logo.svg).
class EasyPocketMark extends StatelessWidget {
  final double size;
  final double radius;

  const EasyPocketMark({super.key, this.size = 56, this.radius = 16});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8B6EFF), Color(0xFF6D4AFF), Color(0xFF4E2FD6)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6D4AFF).withValues(alpha: 0.42),
            blurRadius: size * 0.45,
            offset: Offset(0, size * 0.16),
          ),
        ],
      ),
      child: Icon(
        Icons.account_balance_wallet_rounded,
        color: Colors.white,
        size: size * 0.52,
      ),
    );
  }
}
