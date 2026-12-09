import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/components/components.dart';

/// Baris "Area Kamu: Beji, Depok" dengan tombol "Ubah" di kanan.
class HomeLocationBar extends StatelessWidget {
  const HomeLocationBar({
    super.key,
    required this.area,
    required this.onChange,
  });

  final String area;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(LucideIcons.mapPin, color: SirkulaColors.primary, size: 16),
        const SizedBox(width: SirkulaSpacing.xs + 2),
        Expanded(
          child: Text(
            'Area Kamu: ${area.isEmpty ? 'Semua area' : area}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: SirkulaColors.text),
          ),
        ),
        TextButton(
          onPressed: onChange,
          style: TextButton.styleFrom(
            foregroundColor: SirkulaColors.primary,
            textStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            minimumSize: Size.zero,
            padding: const EdgeInsets.symmetric(
              horizontal: SirkulaSpacing.xs,
              vertical: SirkulaSpacing.sm,
            ),
          ),
          child: const Text('Ubah'),
        ),
      ],
    );
  }
}
