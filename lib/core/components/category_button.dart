import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

/// Ikon kategori: kotak hijau muda membulat dengan label di bawahnya.
class CategoryButton extends StatelessWidget {
  const CategoryButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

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
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: SirkulaColors.accent,
                  borderRadius: BorderRadius.circular(SirkulaRadius.md),
                ),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(height: SirkulaSpacing.xs),
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: SirkulaColors.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
