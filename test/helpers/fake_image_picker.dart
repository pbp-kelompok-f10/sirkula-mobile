import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Pengganti platform `image_picker` untuk tes: tidak ada dialog native,
/// hasil pemilihan ditentukan oleh tes.
class FakeImagePicker extends ImagePickerPlatform
    with MockPlatformInterfaceMixin {
  /// Foto yang "dipilih" pengguna; `null` berarti pemilihan dibatalkan.
  XFile? next;
  int pickCount = 0;

  void willPick(String name, int sizeInBytes) {
    next = _FakeXFile(name, Uint8List(sizeInBytes));
  }

  /// Foto yang isinya gambar PNG 1x1 valid (untuk layar yang menampilkan
  /// pratinjau foto).
  void willPickPng(String name) {
    next = _FakeXFile(name, base64Decode(_onePixelPng));
  }

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    pickCount++;
    return next;
  }
}

/// Memasang [FakeImagePicker] dan mengembalikannya.
FakeImagePicker installFakeImagePicker() {
  final fake = FakeImagePicker();
  ImagePickerPlatform.instance = fake;
  return fake;
}

/// `XFile.fromData` tidak mempertahankan nama berkas di platform non-web,
/// jadi nama dan isinya ditentukan langsung di sini.
class _FakeXFile extends XFile {
  _FakeXFile(this._name, this._bytes) : super('fake/path');

  final String _name;
  final Uint8List _bytes;

  @override
  String get name => _name;

  @override
  Future<int> length() async => _bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;
}

const _onePixelPng =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';
