import 'package:flutter/widgets.dart';

/// Di luar platform Web (Android/iOS/test VM), kembalikan `null` agar UI
/// memakai tombol [googleAuthButton] kustom yang memanggil `signIn()`.
Widget? buildGoogleWebButton({bool isRegister = false}) => null;
