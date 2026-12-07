import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

/// Ikon kategori: kotak hijau pucat membulat dengan label di bawahnya.
/// [highlighted] memberi latar krem untuk kategori yang sedang ditonjolkan.
class CategoryButton extends StatelessWidget {
  const CategoryButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.highlighted = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(SirkulaRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(SirkulaSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: highlighted ? SirkulaColors.beige : SirkulaColors.mint,
                  borderRadius: BorderRadius.circular(SirkulaRadius.md),
                ),
                child: Icon(icon, color: SirkulaColors.primary, size: 24),
              ),
              const SizedBox(height: SirkulaSpacing.xs),
              Text(
                label,
                style: const TextStyle(fontSize: 10, color: SirkulaColors.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
