import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

enum SirkulaButtonVariant {
  /// Hijau gradien, teks putih (contoh: "Login").
  primary,

  /// Krem dengan garis hijau (contoh: "Register" di layar Welcome).
  secondary,
}

/// Tombol utama Sirkula sesuai komponen "Button" di Asset Mobile:
/// hijau (primary), krem outline (secondary), dan abu-abu saat nonaktif.
class SirkulaButton extends StatelessWidget {
  const SirkulaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = SirkulaButtonVariant.primary,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = true,
  });

  const SirkulaButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = true,
  }) : variant = SirkulaButtonVariant.secondary;

  final String label;

  /// `null` membuat tombol nonaktif (abu-abu).
  final VoidCallback? onPressed;
  final SirkulaButtonVariant variant;
  final IconData? icon;
  final IconData? trailingIcon;

  /// Menampilkan indikator proses dan menonaktifkan tombol.
  final bool loading;

  /// Lebar penuh (default) atau selebar isinya.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final primary = variant == SirkulaButtonVariant.primary;
    final foreground = primary
        ? Colors.white
        : (enabled ? SirkulaColors.primary : SirkulaColors.disabled);
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        else if (icon != null)
          Icon(icon, size: 18, color: foreground),
        if (loading || icon != null) const SizedBox(width: SirkulaSpacing.sm),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: foreground,
              fontWeight: FontWeight.w500,
              fontSize: 15,
            ),
          ),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: SirkulaSpacing.sm),
          Icon(trailingIcon, size: 18, color: foreground),
        ],
      ],
    );
    final radius = BorderRadius.circular(SirkulaRadius.md);
    final decoration = BoxDecoration(
      borderRadius: radius,
      gradient: primary && enabled ? SirkulaColors.primaryGradient : null,
      color: primary
          ? (enabled ? null : SirkulaColors.disabled)
          : SirkulaColors.cream,
      border: primary
          ? null
          : Border.all(
              color: enabled ? SirkulaColors.primary : SirkulaColors.disabled,
              width: 1.5,
            ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: decoration,
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? onPressed : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SirkulaSpacing.lg,
                ),
                child: Center(widthFactor: 1, child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
