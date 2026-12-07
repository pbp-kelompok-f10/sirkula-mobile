import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

/// Kolom input sesuai komponen "Input Bar Mobile" di Asset Mobile:
/// label kecil di atas, ikon di kiri, placeholder abu-abu, dan pesan error
/// merah berikon di bawah.
///
/// Untuk password, isi [obscure] dengan true; tombol mata untuk
/// menampilkan/menyembunyikan teks ditambahkan otomatis.
class SirkulaTextField extends StatefulWidget {
  const SirkulaTextField({
    super.key,
    this.controller,
    this.label,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.errorText,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.maxLines = 1,
    this.autofillHints,
  });

  final TextEditingController? controller;

  /// Label kecil di atas kolom (opsional).
  final String? label;
  final String? hintText;
  final IconData? prefixIcon;

  /// Widget di kanan kolom; diabaikan bila [obscure] true.
  final Widget? suffixIcon;

  /// Pesan error di bawah kolom; null berarti tidak ada error.
  final String? errorText;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final int maxLines;
  final Iterable<String>? autofillHints;

  @override
  State<SirkulaTextField> createState() => _SirkulaTextFieldState();
}

class _SirkulaTextFieldState extends State<SirkulaTextField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = widget.errorText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: theme.textTheme.labelMedium?.copyWith(
              color: SirkulaColors.textStrong,
            ),
          ),
          const SizedBox(height: SirkulaSpacing.xs),
        ],
        TextField(
          controller: widget.controller,
          obscureText: _hidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          enabled: widget.enabled,
          maxLines: widget.obscure ? 1 : widget.maxLines,
          autofillHints: widget.autofillHints,
          decoration: InputDecoration(
            hintText: widget.hintText,
            prefixIcon: widget.prefixIcon == null
                ? null
                : Icon(widget.prefixIcon),
            suffixIcon: widget.obscure
                ? IconButton(
                    tooltip: _hidden
                        ? 'Tampilkan password'
                        : 'Sembunyikan password',
                    onPressed: () => setState(() => _hidden = !_hidden),
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  )
                : widget.suffixIcon,
            enabledBorder: error == null
                ? null
                : OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SirkulaRadius.md),
                    borderSide: const BorderSide(color: SirkulaColors.error),
                  ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: SirkulaSpacing.xs),
          Row(
            children: [
              const Icon(
                Icons.error_outline,
                size: 14,
                color: SirkulaColors.error,
              ),
              const SizedBox(width: SirkulaSpacing.xs),
              Expanded(
                child: Text(
                  error,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SirkulaColors.error,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
