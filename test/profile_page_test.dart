import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_image_picker.dart';

import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/profile/profile_page.dart';

class FakeProfileApi extends ApiClient {
  FakeProfileApi({this.authenticated = true});

  bool authenticated;
  Object? profileError;
  bool logoutCalled = false;
  ApiException? uploadError;
  final uploads = <String>[];
  final patches = <Map<String, dynamic>>[];
  int profileRequests = 0;

  Map<String, dynamic> profile = {
    'username': 'budi',
    'full_name': 'Budi Santoso',
    'display_name': 'Budi',
    'bio': 'Suka thrift',
    'location': 'Depok',
    'avatar': '',
  };

  @override
  bool get isAuthenticated => authenticated;

  @override
  Future<dynamic> get(String path) async {
    expect(path, 'accounts/profile/');
    profileRequests++;
    if (profileError != null) throw profileError!;
    return profile;
  }

  @override
  Future<dynamic> patch(String path, Map<String, dynamic> data) async {
    expect(path, 'accounts/profile/');
    patches.add(data);
    profile = {...profile, ...data};
    return profile;
  }

  @override
  Future<dynamic> uploadAvatar(Uint8List bytes, String filename) async {
    uploads.add(filename);
    if (uploadError != null) throw uploadError!;
    return profile;
  }

  @override
  Future<void> logout() async {
    logoutCalled = true;
    authenticated = false;
    notifyListeners();
  }
}

Future<void> _pump(WidgetTester tester, ApiClient api) async {
  tester.view.physicalSize = const Size(430, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: ProfilePage(api: api)),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late FakeProfileApi api;

  setUp(() {
    api = FakeProfileApi();
    addTearDown(api.dispose);
  });

  testWidgets('shows the loaded profile', (tester) async {
    await _pump(tester, api);

    expect(api.profileRequests, 1);
    expect(find.text('Profile Saya'), findsOneWidget);
    expect(find.text('Budi'), findsWidgets);
    expect(find.text('Keluar Akun'), findsOneWidget);
  });

  testWidgets('offers a retry when the profile cannot be loaded', (
    tester,
  ) async {
    api.profileError = const ApiException('Server mati');
    await _pump(tester, api);

    expect(find.textContaining('Gagal memuat profil'), findsOneWidget);

    api.profileError = null;
    await _tap(tester, 'Coba lagi');
    expect(api.profileRequests, 2);
    expect(find.text('Profile Saya'), findsOneWidget);
  });

  testWidgets('edits the profile and saves trimmed values', (tester) async {
    await _pump(tester, api);

    await _tap(tester, 'Edit Profile');
    expect(find.text('Edit Profil'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Budi Santoso'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Budi Santoso'),
      '  Budi Baru  ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Depok'),
      'Jakarta',
    );
    await _tap(tester, 'Simpan Perubahan');

    expect(api.patches, hasLength(1));
    expect(api.patches.single['full_name'], 'Budi Baru');
    expect(api.patches.single['location'], 'Jakarta');
    expect(find.text('Profil berhasil diperbarui!'), findsOneWidget);
    expect(find.text('Profile Saya'), findsOneWidget);
  });

  testWidgets('rejects a too short full name and can cancel editing', (
    tester,
  ) async {
    await _pump(tester, api);

    await _tap(tester, 'Edit Profile');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Budi Santoso'),
      'B',
    );
    await _tap(tester, 'Simpan Perubahan');
    expect(find.text('Nama minimal 2 karakter.'), findsOneWidget);
    expect(api.patches, isEmpty);

    await _tap(tester, 'Batal');
    expect(find.text('Profile Saya'), findsOneWidget);
  });

  testWidgets('logs out through the API', (tester) async {
    await _pump(tester, api);

    await _tap(tester, 'Keluar Akun');

    expect(api.logoutCalled, isTrue);
    expect(api.isAuthenticated, isFalse);
  });

  testWidgets('asks guests to log in instead of loading a profile', (
    tester,
  ) async {
    final guest = FakeProfileApi(authenticated: false);
    addTearDown(guest.dispose);
    await _pump(tester, guest);

    expect(find.text('Masuk untuk melihat profil.'), findsOneWidget);
    expect(guest.profileRequests, 0);
  });

  group('avatar', () {
    late FakeImagePicker picker;
    setUp(() => picker = installFakeImagePicker());

    Future<void> tapAvatar(WidgetTester tester) async {
      await tester.tap(find.byType(CircleAvatar).first);
      await tester.pumpAndSettle();
    }

    testWidgets('uploads the chosen photo', (tester) async {
      picker.willPick('me.jpg', 1024);
      await _pump(tester, api);

      await tapAvatar(tester);

      expect(api.uploads, ['me.jpg']);
      expect(find.text('Foto profil berhasil diperbarui!'), findsOneWidget);
    });

    testWidgets('does nothing when picking is cancelled', (tester) async {
      picker.next = null;
      await _pump(tester, api);

      await tapAvatar(tester);

      expect(picker.pickCount, 1);
      expect(api.uploads, isEmpty);
    });

    testWidgets('rejects photos larger than 2 MB', (tester) async {
      picker.willPick('besar.jpg', 2 * 1024 * 1024 + 1);
      await _pump(tester, api);

      await tapAvatar(tester);

      expect(api.uploads, isEmpty);
      expect(find.text('Ukuran foto maksimal 2 MB.'), findsOneWidget);
    });

    testWidgets('shows an error when the upload fails', (tester) async {
      picker.willPick('me.jpg', 1024);
      api.uploadError = const ApiException('Server menolak foto.');
      await _pump(tester, api);

      await tapAvatar(tester);

      expect(find.textContaining('Gagal mengunggah foto'), findsOneWidget);
    });
  });
}
