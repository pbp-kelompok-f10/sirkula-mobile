import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/components/components.dart';

/// Baris "Label ........ Nilai" di ringkasan pembayaran.
class SummaryRow extends StatelessWidget {
  const SummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: emphasize ? 16 : 13,
      fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
      color: emphasize ? SirkulaColors.primary : SirkulaColors.textStrong,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
