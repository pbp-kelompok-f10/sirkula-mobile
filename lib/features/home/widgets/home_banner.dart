import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/components/components.dart';

/// Banner hijau tua "Gaya baru. Tanpa harus baru." di bawah baris lokasi.
class HomeBanner extends StatelessWidget {
  const HomeBanner({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        SirkulaSpacing.lg,
        SirkulaSpacing.lg,
        SirkulaSpacing.lg,
        SirkulaSpacing.lg + 2,
      ),
      decoration: BoxDecoration(
        color: SirkulaColors.navbar,
        borderRadius: BorderRadius.circular(SirkulaRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'PAKAI LAGI, BERARTI LAGI',
                  style: TextStyle(
                    color: SirkulaColors.highlight,
                    fontSize: 9,
                    letterSpacing: .3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                LucideIcons.gitCompareArrows,
                color: SirkulaColors.highlight,
                size: 24,
              ),
            ],
          ),
          const SizedBox(height: SirkulaSpacing.xs),
          const Text(
            'Gaya baru.\nTanpa harus baru.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              height: 1.3,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: SirkulaSpacing.md),
          const Text(
            'Barter dan thrift, mulai dari sekitarmu.',
            style: TextStyle(color: Colors.white, fontSize: 11),
          ),
          const SizedBox(height: SirkulaSpacing.md),
          FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: SirkulaColors.highlight,
              foregroundColor: SirkulaColors.primary,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              textStyle: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(SirkulaRadius.sm),
              ),
            ),
            child: const Text('Jelajahi sekarang'),
          ),
        ],
      ),
    );
  }
}
