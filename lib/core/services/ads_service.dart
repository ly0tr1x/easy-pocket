import 'package:flutter/material.dart';

/// Optional, non-intrusive banner slot for sustainability.
/// Disabled by default in open-source/FOSS builds and controlled via Settings.
/// Replace [buildBannerContent] with Google Mobile Ads `AdWidget` when AdMob IDs are configured.
class AdBannerSlot extends StatelessWidget {
  final bool enabled;
  final VoidCallback? onSupportTap;

  const AdBannerSlot({
    super.key,
    required this.enabled,
    this.onSupportTap,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(Icons.favorite_outline_rounded, size: 18, color: cs.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Easy Pocket es 100% gratis y open source. Este espacio reservado admite un banner discreto o apoyos.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.75),
                  ),
            ),
          ),
          if (onSupportTap != null)
            TextButton(
              onPressed: onSupportTap,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text('Apoyar'),
            ),
        ],
      ),
    );
  }
}
