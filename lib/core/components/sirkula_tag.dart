import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

/// Label kecil berlatar hijau pucat, misalnya "Barter" atau "Thrift" di
/// kartu produk dan di detail produk.
class SirkulaTag extends StatelessWidget {
  const SirkulaTag(
    this.label, {
    super.key,
    this.color = SirkulaColors.primary,
    this.background = SirkulaColors.mint,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(SirkulaSpacing.xs),
      ),
      child: Text(label, style: TextStyle(fontSize: 11, color: color)),
    );
  }
}
