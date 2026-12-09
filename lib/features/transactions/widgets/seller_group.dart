import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/components/components.dart';

/// Kotak barang dari satu penjual: nama penjual (dan tombol "Chat" bila
/// [onChat] diisi) di atas,
/// lalu daftar barangnya.
class SellerGroup extends StatelessWidget {
  const SellerGroup({
    super.key,
    required this.seller,
    required this.children,
    this.onChat,
  });

  final String seller;
  final List<Widget> children;
  final VoidCallback? onChat;

  static const line = Color(0xffc9d6c2);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SirkulaColors.background,
        borderRadius: BorderRadius.circular(SirkulaRadius.lg),
        border: Border.all(color: line),
      ),
      padding: const EdgeInsets.fromLTRB(
        SirkulaSpacing.md,
        SirkulaSpacing.sm,
        SirkulaSpacing.md,
        SirkulaSpacing.sm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.shirt,
                size: 20,
                color: SirkulaColors.primary,
              ),
              const SizedBox(width: SirkulaSpacing.sm),
              Expanded(
                child: Text(
                  seller,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SirkulaColors.primary,
                  ),
                ),
              ),
              if (onChat != null)
                OutlinedButton(
                  onPressed: onChat,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SirkulaColors.primary,
                    visualDensity: VisualDensity.compact,
                    // Tema global membuat tombol selebar layar; di sini
                    // cukup selebar teksnya.
                    minimumSize: const Size(72, 36),
                    side: const BorderSide(
                      color: Color(0xffdfe6da),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(SirkulaRadius.md),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Chat'),
                ),
            ],
          ),
          const SizedBox(height: SirkulaSpacing.sm),
          const Divider(color: Color(0xffe4e4dc)),
          ...children,
        ],
      ),
    );
  }
}
