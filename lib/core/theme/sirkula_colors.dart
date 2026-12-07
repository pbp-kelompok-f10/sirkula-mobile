import 'package:flutter/material.dart';

/// Token warna Sirkula dari Figma (halaman "Mobile" dan "Asset Mobile").
///
/// Pakai token ini, bukan kode warna langsung, supaya semua halaman seragam
/// dan warna cukup diubah di satu tempat.
abstract final class SirkulaColors {
  // Hijau utama
  /// Hijau tua: tombol utama, teks judul aksen, navbar bawah.
  static const primary = Color(0xff1c472f);

  /// Ujung terang gradien hijau (tombol dan banner).
  static const primaryLight = Color(0xff3f7a55);

  /// Latar navbar bawah.
  static const navbar = Color(0xff2b4a35);

  /// Hijau muda: tombol ikon kotak, ikon kategori, tautan "Lihat Semua".
  static const accent = Color(0xff6cc48a);

  /// Hijau sangat muda: latar ikon terpilih di navbar.
  static const accentSoft = Color(0xffe3f2e8);

  /// Hijau pucat: latar tombol ikon, kotak kategori, dan label produk.
  static const mint = Color(0xffecf3e4);

  /// Kuning-lime terang: tombol dan aksen di atas latar hijau tua.
  static const highlight = Color(0xffe3ef92);

  /// Krem kekuningan: kartu ajakan (misalnya kartu Wardrobe di Beranda).
  static const beige = Color(0xffefecd6);

  // Netral
  /// Latar halaman (putih gading).
  static const background = Color(0xfffefef9);

  /// Latar krem untuk kartu login/register dan chip.
  static const cream = Color(0xfffbfbf1);

  /// Isi kolom input dan kolom pencarian.
  static const inputFill = Color(0xffececec);

  /// Garis tepi kartu dan pemisah.
  static const border = Color(0xffc9c9c9);

  /// Placeholder foto produk.
  static const photoPlaceholder = Color(0xffe2e2e2);

  /// Teks judul bagian (abu tua).
  static const textStrong = Color(0xff3d3d3d);

  /// Teks biasa.
  static const text = Color(0xff1f1f1f);

  /// Teks sekunder dan placeholder.
  static const textMuted = Color(0xff8a8a8a);

  /// Tombol nonaktif.
  static const disabled = Color(0xffbdbdbd);

  /// Pesan error pada input.
  static const error = Color(0xffd64545);

  // Palet CP1 (aksen tambahan dari Asset Mobile)
  static const sand = Color(0xffeae0d5);
  static const lime = Color(0xffeef2c4);
  static const mustard = Color(0xfff6d27a);
  static const olive = Color(0xff5d7239);
  static const forest = Color(0xff273322);
  static const bark = Color(0xff3b3228);
  static const slate = Color(0xff5a6e7a);

  /// Gradien tombol utama dan banner.
  static const primaryGradient = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [primary, primaryLight],
  );
}
