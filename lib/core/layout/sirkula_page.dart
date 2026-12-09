import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';

/// Kerangka dasar halaman Sirkula, mirip `base.html` di Django:
/// setiap halaman "meng-extend" kerangka ini lalu mengisi bagian yang
/// dibutuhkan saja.
///
/// - [header]: bagian atas, misalnya `SirkulaHeader` atau `SirkulaSearchBar`.
/// - [body]: isi halaman.
/// - [bottom]: bagian bawah yang menempel, misalnya tombol aksi.
///
/// ```dart
/// SirkulaPage(
///   header: const SirkulaHeader(title: 'Keranjang'),
///   body: ListView(children: [...]),
///   bottom: SirkulaButton(label: 'Checkout', onPressed: _checkout),
/// )
/// ```
class SirkulaPage extends StatelessWidget {
  const SirkulaPage({
    super.key,
    required this.body,
    this.header,
    this.bottom,
    this.padBody = false,
    this.showHeaderDivider = false,
    this.backgroundColor = SirkulaColors.background,
  });

  final Widget body;
  final Widget? header;
  final Widget? bottom;

  /// True: isi diberi jarak kiri-kanan standar ([SirkulaSpacing.page]).
  final bool padBody;

  /// True: garis tipis di bawah header, seperti di Beranda Figma.
  final bool showHeaderDivider;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sirkulaStatusBarStyle,
      child: Scaffold(
        backgroundColor: backgroundColor,
        body: Column(
          children: [
            ?header,
            if (header != null && showHeaderDivider) const Divider(),
            Expanded(
              child: padBody
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SirkulaSpacing.page,
                      ),
                      child: body,
                    )
                  : body,
            ),
            if (bottom != null)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(SirkulaSpacing.page),
                  child: bottom,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
