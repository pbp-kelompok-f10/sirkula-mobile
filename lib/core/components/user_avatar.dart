import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';

/// Lingkaran berisi huruf awal nama, seperti avatar penjual di Keranjang.
/// Bila [imageUrl] ada, foto ditampilkan sebagai gantinya.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 32,
  });

  final String name;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final url = imageUrl;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: SirkulaColors.accentSoft,
      foregroundImage: url == null || url.isEmpty ? null : NetworkImage(url),
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * .45,
          fontWeight: FontWeight.w600,
          color: SirkulaColors.primary,
        ),
      ),
    );
  }
}
