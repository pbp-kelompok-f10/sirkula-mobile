import 'dart:io';
import 'dart:typed_data';

/// Membuat PNG RGB sederhana tanpa berkas biner di repo.
///
/// [paint] mengembalikan warna `0xRRGGBB` untuk setiap piksel.
Uint8List makePng(int width, int height, int Function(int x, int y) paint) {
  final raw = BytesBuilder();
  for (var y = 0; y < height; y++) {
    raw.addByte(0); // filter: none
    for (var x = 0; x < width; x++) {
      final rgb = paint(x, y);
      raw
        ..addByte((rgb >> 16) & 0xff)
        ..addByte((rgb >> 8) & 0xff)
        ..addByte(rgb & 0xff);
    }
  }
  final out = BytesBuilder()
    ..add(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 2); // truecolor
  _chunk(out, 'IHDR', header.buffer.asUint8List());
  _chunk(out, 'IDAT', Uint8List.fromList(ZLibCodec().encode(raw.toBytes())));
  _chunk(out, 'IEND', Uint8List(0));
  return out.toBytes();
}

void _chunk(BytesBuilder out, String type, Uint8List data) {
  final typeBytes = type.codeUnits;
  out.add((ByteData(4)..setUint32(0, data.length)).buffer.asUint8List());
  out.add(typeBytes);
  out.add(data);
  final crc = _crc32([...typeBytes, ...data]);
  out.add((ByteData(4)..setUint32(0, crc)).buffer.asUint8List());
}

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xedb88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> bytes) {
  var crc = 0xffffffff;
  for (final b in bytes) {
    crc = _crcTable[(crc ^ b) & 0xff] ^ (crc >> 8);
  }
  return crc ^ 0xffffffff;
}

const _background = 0xf4f1ea;

/// Kaos lengan pendek berwarna [color] di atas latar terang.
Uint8List tshirtPng(int color) => makePng(320, 320, (x, y) {
  final body = x >= 95 && x < 225 && y >= 70 && y < 290;
  final sleeves = y >= 70 && y < 140 && x >= 40 && x < 280;
  final neck = y < 95 && x >= 135 && x < 185 && y >= 70;
  return (body || sleeves) && !neck ? color : _background;
});

/// Celana panjang berwarna [color] di atas latar terang.
Uint8List pantsPng(int color) => makePng(320, 320, (x, y) {
  final waist = y >= 30 && y < 80 && x >= 90 && x < 230;
  final leftLeg = y >= 80 && y < 300 && x >= 90 && x < 155;
  final rightLeg = y >= 80 && y < 300 && x >= 165 && x < 230;
  return waist || leftLeg || rightLeg ? color : _background;
});
