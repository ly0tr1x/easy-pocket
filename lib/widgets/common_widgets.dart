import 'package:flutter/material.dart';
import '../data/models/enums.dart';
import '../core/utils/formatters.dart';

class TabularAmountText extends StatelessWidget {
  final double amount;
  final CurrencyCode currency;
  final bool hidden;
  final bool showSign;
  final TextStyle? style;

  const TabularAmountText({
    super.key,
    required this.amount,
    required this.currency,
    this.hidden = false,
    this.showSign = false,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.titleMedium;
    return Text(
      Formatters.money(amount, currency, hidden: hidden, showSign: showSign),
      style: base?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: cs.primary,
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: cs.primary, size: 26),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.65),
                  ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 14),
              FilledButton.tonal(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class RatePill extends StatelessWidget {
  final String label;
  final String value;
  final Color? accent;

  const RatePill({
    super.key,
    required this.label,
    required this.value,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tint = accent ?? cs.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tint.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: cs.onSurface.withValues(alpha: 0.62),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: tint,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

IconData categoryIconData(String key) => switch (key) {
      'market' => Icons.shopping_cart_rounded,
      'food' => Icons.restaurant_rounded,
      'transport' => Icons.directions_car_rounded,
      'health' => Icons.favorite_rounded,
      'home' => Icons.home_rounded,
      'services' => Icons.bolt_rounded,
      'internet' => Icons.wifi_rounded,
      'cashea' => Icons.credit_score_rounded,
      'fun' => Icons.celebration_rounded,
      'edu' => Icons.school_rounded,
      'clothes' => Icons.checkroom_rounded,
      'exchange' => Icons.swap_horiz_rounded,
      'salary' => Icons.payments_rounded,
      'freelance' => Icons.laptop_mac_rounded,
      'remittance' => Icons.public_rounded,
      'gift' => Icons.card_giftcard_rounded,
      'pet' => Icons.pets_rounded,
      'gym' => Icons.fitness_center_rounded,
      'baby' => Icons.child_friendly_rounded,
      'tech' => Icons.devices_rounded,
      'coffee' => Icons.local_cafe_rounded,
      'music' => Icons.music_note_rounded,
      'movie' => Icons.movie_rounded,
      'flight' => Icons.flight_rounded,
      'savings' => Icons.savings_rounded,
      'work' => Icons.work_rounded,
      'car' => Icons.local_gas_station_rounded,
      'beauty' => Icons.spa_rounded,
      _ => Icons.category_rounded,
    };

class CategoryIconBox extends StatelessWidget {
  final String iconKey;
  final Color color;
  final double size;

  const CategoryIconBox({
    super.key,
    required this.iconKey,
    required this.color,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Icon(
        categoryIconData(iconKey),
        color: color,
        size: size * 0.5,
      ),
    );
  }
}

