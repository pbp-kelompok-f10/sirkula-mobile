import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/components/components.dart';

import '../data/transactions_repository.dart';

/// Label status pesanan berwarna, misalnya "Dikirim" atau "Selesai".
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final dynamic status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch ('$status') {
      'PENDING' => (SirkulaColors.highlight, SirkulaColors.primary),
      'CONFIRMED' => (SirkulaColors.mint, SirkulaColors.primary),
      'SHIPPED' => (SirkulaColors.accentSoft, SirkulaColors.primary),
      'COMPLETED' => (SirkulaColors.navbar, Colors.white),
      'CANCELLED' => (const Color(0xfffbe3e3), SirkulaColors.error),
      _ => (SirkulaColors.inputFill, SirkulaColors.textStrong),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(SirkulaRadius.pill),
      ),
      child: Text(
        orderStatusLabel(status),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
