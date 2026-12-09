import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

/// Chip outline hijau berlatar krem (komponen "Chip" di Asset Mobile).
/// Saat [selected], chip terisi hijau tua dengan teks putih.
class SirkulaChip extends StatelessWidget {
  const SirkulaChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : SirkulaColors.primary;
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? SirkulaColors.primary : SirkulaColors.cream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkulaRadius.sm),
          side: const BorderSide(color: SirkulaColors.primary),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(SirkulaRadius.sm),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SirkulaSpacing.sm,
              vertical: 6,
            ),
            // Mengecil sendiri bila chip dibagi rata di layar sempit.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 14, color: foreground),
                    const SizedBox(width: SirkulaSpacing.xs),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12,
                      color: foreground,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Deretan chip pilihan tunggal dalam satu baris yang bisa digeser,
/// misalnya Untuk Kamu / Barter / Thrift / Terbaru.
class FilterChips<T> extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.expand = false,
  });

  /// Nilai → label yang ditampilkan, sesuai urutan.
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  /// True: chip dibagi rata selebar layar (seperti di Beranda Figma).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final chips = [
      for (final entry in options.entries)
        SirkulaChip(
          label: entry.value,
          selected: entry.key == selected,
          onTap: () => onSelected(entry.key),
        ),
    ];
    if (expand) {
      return Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: SirkulaSpacing.sm),
            Expanded(child: chips[i]),
          ],
        ],
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: SirkulaSpacing.sm),
            chips[i],
          ],
        ],
      ),
    );
  }
}
