import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

/// Kolom pencarian abu-abu membulat. Tombol di kiri ([leading], misalnya
/// tombol kembali) dan di kanan ([actions]) bersifat opsional.
///
/// Dipakai di header Beranda dan halaman hasil pencarian.
class SirkulaSearchBar extends StatelessWidget {
  const SirkulaSearchBar({
    super.key,
    this.controller,
    this.onSubmitted,
    this.hintText = 'Cari baju, thrift atau barter...',
    this.leading,
    this.actions = const [],
    this.autofocus = false,
  });

  final TextEditingController? controller;
  final ValueChanged<String>? onSubmitted;
  final String hintText;
  final Widget? leading;
  final List<Widget> actions;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (leading != null) ...[
          leading!,
          const SizedBox(width: SirkulaSpacing.sm),
        ],
        Expanded(
          child: SizedBox(
            height: 44,
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmitted,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: SirkulaColors.textMuted,
                ),
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
        for (final action in actions) ...[
          const SizedBox(width: SirkulaSpacing.sm),
          action,
        ],
      ],
    );
  }
}

/// Tombol ikon kotak 44×44, seperti di samping kolom pencarian Figma.
/// [filled] hijau muda (default) atau outline hijau tua.
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = true,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 44,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: filled ? SirkulaColors.accent : Colors.transparent,
          foregroundColor: filled ? Colors.white : SirkulaColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SirkulaRadius.sm + 2),
            side: filled
                ? BorderSide.none
                : const BorderSide(color: SirkulaColors.primary),
          ),
        ),
        icon: Icon(icon, size: 22),
      ),
    );
  }
}
