import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

/// Tombol kembali kotak bergaris (seperti "<" di Keranjang Figma).
class SirkulaBackButton extends StatelessWidget {
  const SirkulaBackButton({super.key, this.onPressed, this.filled = false});

  /// Default: `Navigator.maybePop`.
  final VoidCallback? onPressed;

  /// True: kotak hijau muda (seperti di halaman pencarian Figma).
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 36,
      child: IconButton(
        tooltip: 'Kembali',
        padding: EdgeInsets.zero,
        onPressed: onPressed ?? () => Navigator.maybePop(context),
        style: IconButton.styleFrom(
          backgroundColor: filled ? SirkulaColors.accent : Colors.transparent,
          foregroundColor: filled ? Colors.white : SirkulaColors.textStrong,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SirkulaRadius.sm),
            side: filled
                ? BorderSide.none
                : const BorderSide(color: SirkulaColors.textStrong),
          ),
        ),
        icon: const Icon(Icons.chevron_left, size: 22),
      ),
    );
  }
}

/// Header halaman: tombol kembali (opsional), judul, dan aksi di kanan,
/// seperti "< Keranjang (n)        Kelola" di Figma.
class SirkulaHeader extends StatelessWidget implements PreferredSizeWidget {
  const SirkulaHeader({
    super.key,
    required this.title,
    this.showBack,
    this.onBack,
    this.actions = const [],
  });

  final String title;

  /// Null: otomatis tampil bila halaman bisa di-pop.
  final bool? showBack;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final back = showBack ?? Navigator.canPop(context);
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: preferredSize.height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SirkulaSpacing.page),
          child: Row(
            children: [
              if (back) ...[
                SirkulaBackButton(onPressed: onBack),
                const SizedBox(width: SirkulaSpacing.md),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: SirkulaColors.textStrong,
                  ),
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}
