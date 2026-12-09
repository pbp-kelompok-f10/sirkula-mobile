import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

/// Merender tombol resmi Google Identity Services (GIS) untuk Flutter Web.
/// Hasil login diterima lewat stream `GoogleSignIn.onCurrentUserChanged`.
Widget? buildGoogleWebButton({bool isRegister = false}) {
  try {
    return web.renderButton(
      configuration: web.GSIButtonConfiguration(
        type: web.GSIButtonType.standard,
        theme: web.GSIButtonTheme.outline,
        size: web.GSIButtonSize.large,
        text: isRegister
            ? web.GSIButtonText.signupWith
            : web.GSIButtonText.continueWith,
        shape: web.GSIButtonShape.rectangular,
        logoAlignment: web.GSIButtonLogoAlignment.left,
        locale: 'id',
      ),
    );
  } catch (_) {
    // Jika plugin web belum terinisialisasi (mis. clientId belum diatur),
    // fallback ke tombol standar agar layar tidak menampilkan error merah.
    return null;
  }
}
