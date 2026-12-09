import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/profile/auth_widgets.dart';
import 'package:sirkula_mobile/features/profile/login_page.dart';
import 'package:sirkula_mobile/features/profile/register_address_page.dart';
import 'package:sirkula_mobile/features/profile/register_page.dart';
import 'package:sirkula_mobile/features/profile/welcome_page.dart';

class FakeAuthApi extends ApiClient {
  ApiException? loginError;
  ApiException? registerError;
  final loginCalls = <(String, String)>[];
  final registerCalls = <Map<String, String>>[];

  @override
  Future<void> login(String email, String password) async {
    loginCalls.add((email, password));
    if (loginError != null) throw loginError!;
  }

  @override
  Future<dynamic> register({
    required String fullName,
    required String email,
    required String password,
    String location = '',
  }) async {
    registerCalls.add({
      'full_name': fullName,
      'email': email,
      'password': password,
      'location': location,
    });
    if (registerError != null) throw registerError!;
    return <String, dynamic>{};
  }
}

/// Halaman auth diposisikan absolut mengikuti frame Figma 402 x 874.
Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pumpAndSettle();
}

Finder _input(int field) => find.descendant(
  of: find.byType(AuthTextField).at(field),
  matching: find.byType(EditableText),
);

Future<void> _type(WidgetTester tester, int field, String text) async {
  await tester.enterText(_input(field), text);
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late FakeAuthApi api;

  setUp(() {
    api = FakeAuthApi();
    addTearDown(api.dispose);
  });

  group('WelcomePage', () {
    testWidgets('opens the login and register pages', (tester) async {
      await _pump(tester, WelcomePage(api: api));

      await _tapText(tester, 'Login');
      expect(find.byType(LoginPage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await _tapText(tester, 'Register');
      expect(find.byType(RegisterPage), findsOneWidget);
    });
  });

  group('LoginPage', () {
    testWidgets('validates email and password before calling the API', (
      tester,
    ) async {
      await _pump(tester, LoginPage(api: api));

      await _tapText(tester, 'Login');
      expect(find.text('Masukkan email yang valid.'), findsOneWidget);
      expect(find.text('Password wajib diisi.'), findsOneWidget);
      expect(api.loginCalls, isEmpty);
    });

    testWidgets('sends trimmed email and password on submit', (tester) async {
      await _pump(tester, LoginPage(api: api));

      await _type(tester, 0, '  user@example.com ');
      await _type(tester, 1, 'secret');
      await _tapText(tester, 'Login');

      expect(api.loginCalls, [('user@example.com', 'secret')]);
    });

    testWidgets('shows the API error message when login is rejected', (
      tester,
    ) async {
      api.loginError = const ApiException(
        'Email atau kata sandi tidak valid.',
        statusCode: 400,
      );
      await _pump(tester, LoginPage(api: api));

      await _type(tester, 0, 'user@example.com');
      await _type(tester, 1, 'wrong');
      await _tapText(tester, 'Login');

      expect(find.text('Email atau kata sandi tidak valid.'), findsOneWidget);
    });

    testWidgets('hides the password by default and opens register', (
      tester,
    ) async {
      await _pump(tester, LoginPage(api: api));

      expect(tester.widget<EditableText>(_input(1)).obscureText, isTrue);

      await _tapText(tester, 'Register.');
      expect(find.byType(RegisterPage), findsOneWidget);
    });
  });

  group('RegisterPage', () {
    testWidgets('validates name, email, password length and confirmation', (
      tester,
    ) async {
      await _pump(tester, RegisterPage(api: api));

      await _tapText(tester, 'Next');
      expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
      expect(find.text('Masukkan email yang valid.'), findsOneWidget);
      expect(find.text('Password minimal 8 karakter.'), findsOneWidget);

      await _type(tester, 0, 'Budi');
      await _type(tester, 1, 'budi@example.com');
      await _type(tester, 2, 'password123');
      await _type(tester, 3, 'berbeda123');
      await _tapText(tester, 'Next');
      expect(find.text('Konfirmasi password tidak sama.'), findsOneWidget);
      expect(find.byType(RegisterAddressPage), findsNothing);
    });

    testWidgets('moves to the address step when the form is valid', (
      tester,
    ) async {
      await _pump(tester, RegisterPage(api: api));

      await _type(tester, 0, 'Budi');
      await _type(tester, 1, 'budi@example.com');
      await _type(tester, 2, 'password123');
      await _type(tester, 3, 'password123');
      await _tapText(tester, 'Next');

      expect(find.byType(RegisterAddressPage), findsOneWidget);
    });
  });

  group('RegisterAddressPage', () {
    Future<void> pumpAddress(WidgetTester tester) => _pump(
      tester,
      RegisterAddressPage(
        api: api,
        fullName: 'Budi',
        email: 'budi@example.com',
        password: 'password123',
      ),
    );

    testWidgets('requires an address before registering', (tester) async {
      await pumpAddress(tester);

      await _tapText(tester, 'Register');
      expect(find.text('Detail alamat wajib diisi.'), findsOneWidget);
      expect(api.registerCalls, isEmpty);
    });

    testWidgets('registers with the typed address and returns to login', (
      tester,
    ) async {
      await pumpAddress(tester);

      await _type(tester, 0, 'Depok');
      await tester.pump(const Duration(milliseconds: 100));
      await _tapText(tester, 'Register');

      expect(api.registerCalls, [
        {
          'full_name': 'Budi',
          'email': 'budi@example.com',
          'password': 'password123',
          'location': 'Depok',
        },
      ]);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Pendaftaran berhasil. Silakan login.'), findsOneWidget);
    });

    testWidgets('shows the API error when registration fails', (tester) async {
      api.registerError = const ApiException('Email sudah terdaftar.');
      await pumpAddress(tester);

      await _type(tester, 0, 'Depok');
      await tester.pump(const Duration(milliseconds: 100));
      await _tapText(tester, 'Register');

      expect(find.text('Email sudah terdaftar.'), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });
  });
}
