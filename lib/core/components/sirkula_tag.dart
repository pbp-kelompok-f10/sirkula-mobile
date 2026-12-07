import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

/// Label kecil berbentuk pil, misalnya "Barter" atau "Thrift" di kartu
/// produk dan di detail produk.
class SirkulaTag extends StatelessWidget {
  const SirkulaTag(this.label, {super.key, this.color = SirkulaColors.primary});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: SirkulaSpacing.sm),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SirkulaRadius.pill),
        border: Border.all(color: color, width: .8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, color: color, height: 1.6),
      ),
    );
  }
}
