import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/profile/change_password_page.dart';

class _PasswordApi extends ApiClient {
  final posts = <Map<String, dynamic>>[];
  ApiException? error;

  @override
  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    expect(path, 'accounts/password/');
    posts.add(data);
    if (error != null) throw error!;
    return {'detail': 'Password berhasil diubah.'};
  }
}

Future<void> _fill(
  WidgetTester tester,
  String old,
  String next,
  String confirm,
) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), old);
  await tester.enterText(fields.at(1), next);
  await tester.enterText(fields.at(2), confirm);
  await tester.tap(find.text('Simpan password'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('validates locally, shows server errors and saves', (
    tester,
  ) async {
    final api = _PasswordApi();
    addTearDown(api.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangePasswordPage(api: api),
                ),
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    await _fill(tester, 'lama', 'Password-baru-1', 'beda');
    expect(find.text('Konfirmasi password tidak sama.'), findsOneWidget);
    expect(api.posts, isEmpty);

    api.error = const ApiException('Password lama salah.', statusCode: 400);
    await _fill(tester, 'lama', 'Password-baru-1', 'Password-baru-1');
    expect(find.text('Password lama salah.'), findsOneWidget);

    api.error = null;
    await _fill(tester, 'benar', 'Password-baru-1', 'Password-baru-1');
    expect(api.posts.last, {
      'old_password': 'benar',
      'new_password': 'Password-baru-1',
    });
    expect(find.byType(ChangePasswordPage), findsNothing);
    expect(find.text('Password berhasil diubah.'), findsOneWidget);
  });
}
