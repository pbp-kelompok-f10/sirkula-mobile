import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/components/components.dart';

/// Tab pilihan tunggal yang dibagi rata selebar layar, seperti
/// "Semua / Beli Thrift / Ajuan Barter" di Keranjang Figma.
class SegmentTabs<T> extends StatelessWidget {
  const SegmentTabs({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  /// Nilai → label, sesuai urutan tampil.
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  static const _line = Color(0xffdfe6da);

  @override
  Widget build(BuildContext context) {
    final entries = options.entries.toList();
    return Row(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(width: SirkulaSpacing.sm),
          Expanded(child: _tab(entries[i].key, entries[i].value)),
        ],
      ],
    );
  }

  Widget _tab(T value, String label) {
    final active = value == selected;
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? SirkulaColors.navbar : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkulaRadius.md),
          side: BorderSide(
            color: active ? SirkulaColors.navbar : _line,
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(SirkulaRadius.md),
          onTap: () => onSelected(value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: active ? Colors.white : SirkulaColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
