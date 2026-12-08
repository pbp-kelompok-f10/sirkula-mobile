import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/components/components.dart';

/// Kartu krem "Lemari penuh cerita baru" yang mengajak membuka Wardrobe.
class WardrobePromoCard extends StatelessWidget {
  const WardrobePromoCard({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        SirkulaSpacing.lg,
        SirkulaSpacing.lg,
        SirkulaSpacing.lg,
        SirkulaSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: SirkulaColors.beige,
        borderRadius: BorderRadius.circular(SirkulaRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(LucideIcons.shirt, color: SirkulaColors.primary, size: 22),
              SizedBox(width: SirkulaSpacing.md),
              Expanded(
                child: Text(
                  'Lemari penuh cerita baru',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: SirkulaColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SirkulaSpacing.md),
          const Text(
            'Simpan koleksimu, temukan gaya baru, dan beri pakaian '
            'kesempatan kedua.',
            style: TextStyle(
              fontSize: 11,
              height: 1.5,
              color: SirkulaColors.textMuted,
            ),
          ),
          const SizedBox(height: SirkulaSpacing.sm),
          TextButton(
            onPressed: onOpen,
            style: TextButton.styleFrom(
              foregroundColor: SirkulaColors.primary,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 40),
              textStyle: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
            child: const Text('Buka Wardrobe  →'),
          ),
        ],
      ),
    );
  }
}
