import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/components/components.dart';

/// Bar bawah Keranjang: total tagihan dan tombol aksi utama.
class CartSummaryBar extends StatelessWidget {
  const CartSummaryBar({
    super.key,
    required this.title,
    required this.amount,
    required this.note,
    required this.actionLabel,
    required this.onAction,
    this.loading = false,
    this.destructive = false,
  });

  final String title;
  final String amount;
  final String note;
  final String actionLabel;

  /// Null membuat tombol nonaktif.
  final VoidCallback? onAction;
  final bool loading;

  /// True untuk aksi hapus (mode "Kelola").
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? SirkulaColors.error : SirkulaColors.navbar;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xffe4e4dc))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SirkulaSpacing.page,
            SirkulaSpacing.md,
            SirkulaSpacing.page,
            SirkulaSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SirkulaColors.textMuted,
                          ),
                        ),
                        Text(
                          amount,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: SirkulaColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: SirkulaSpacing.md),
                  FilledButton(
                    onPressed: loading ? null : onAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: color,
                      disabledBackgroundColor: SirkulaColors.disabled,
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white,
                      minimumSize: const Size(140, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(SirkulaRadius.md),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: loading
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(actionLabel),
                  ),
                ],
              ),
              const SizedBox(height: SirkulaSpacing.xs),
              Text(
                note,
                style: const TextStyle(
                  fontSize: 11,
                  color: SirkulaColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
