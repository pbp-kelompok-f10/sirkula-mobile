import 'package:flutter/material.dart';

const _green = Color(0xFF204D38);

/// Lembar informasi "Pusat bantuan" di halaman profil.
Future<void> showHelpCenterSheet(BuildContext context) => _showInfoSheet(
  context,
  title: 'Pusat bantuan',
  sections: const [
    (
      'Bagaimana cara membeli barang thrift?',
      'Buka produk di Marketplace, tekan "+ Keranjang", lalu checkout dari '
          'tab Thrift. Pembayaran langsung diproses setelah pesanan dibuat.',
    ),
    (
      'Bagaimana cara barter?',
      'Tambahkan produk bertipe Barter di Produk Saya, buka produk barter '
          'milik orang lain, lalu tekan "Hubungi Pemilik" untuk mengajukan '
          'tukar. Pantau ajuanmu di tab Barter.',
    ),
    (
      'Pesanan dibatalkan penjual?',
      'Produk otomatis bisa dibeli lagi dan statusnya terlihat di detail '
          'pesanan.',
    ),
    (
      'Mix & Match tidak memberi hasil?',
      'Pastikan Lemari Virtual punya minimal satu Kaos/Kemeja/Outer dan satu '
          'Celana aktif yang berfoto.',
    ),
  ],
);

/// Lembar informasi "Tentang Sirkula" di halaman profil.
Future<void> showAboutSirkulaSheet(BuildContext context) => _showInfoSheet(
  context,
  title: 'Tentang Sirkula',
  sections: const [
    (
      'Sirkula',
      'Aplikasi thrift dan barter pakaian untuk memperpanjang umur pakaian '
          'yang masih layak pakai, dimulai dari lingkungan sekitarmu.',
    ),
    (
      'Fitur',
      'Marketplace thrift & barter, Discovery Map, Lemari Virtual, dan '
          'Mix & Match berbasis AI.',
    ),
    ('Dibuat oleh', 'Kelompok F10 — Pemrograman Berbasis Platform.'),
  ],
);

Future<void> _showInfoSheet(
  BuildContext context, {
  required String title,
  required List<(String, String)> sections,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: _green,
              ),
            ),
            for (final (heading, body) in sections) ...[
              const SizedBox(height: 16),
              Text(
                heading,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _green,
                ),
              ),
              const SizedBox(height: 4),
              Text(body),
            ],
          ],
        ),
      ),
    ),
  );
}
