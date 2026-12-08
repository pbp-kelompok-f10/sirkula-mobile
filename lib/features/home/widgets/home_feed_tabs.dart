import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/components/components.dart';

/// Tab teks di atas daftar produk Beranda: tab aktif berupa pil hijau tua,
/// tab lain teks biasa.
class HomeFeedTabs<T> extends StatelessWidget {
  const HomeFeedTabs({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: SirkulaSpacing.xs,
      runSpacing: SirkulaSpacing.xs,
      children: [
        for (final entry in options.entries)
          Semantics(
            button: true,
            selected: entry.key == selected,
            child: Material(
              color: entry.key == selected
                  ? SirkulaColors.navbar
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(SirkulaRadius.sm),
              child: InkWell(
                borderRadius: BorderRadius.circular(SirkulaRadius.sm),
                onTap: () => onSelected(entry.key),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SirkulaSpacing.sm,
                    vertical: SirkulaSpacing.sm,
                  ),
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      fontSize: 13,
                      color: entry.key == selected
                          ? Colors.white
                          : SirkulaColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
