import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sirkula_mobile/core/api_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'login sends credentials and uses the token for profile requests',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final paths = <String>[];
      final client = ApiClient(
        client: MockClient((request) async {
          expect(request.url.scheme, 'https');
          expect(request.url.host, 'zayyan-ramadzaki-sirkula.pws.cs.ui.ac.id');
          paths.add(request.url.path);
          if (request.url.path.endsWith('/accounts/login/')) {
            expect(jsonDecode(request.body), {
              'email': 'user@example.com',
              'password': 'secret',
            });
            return http.Response('{"token":"example-token"}', 200);
          }
          expect(request.headers['Authorization'], 'Token example-token');
          return http.Response('{"display_name":"Pengguna"}', 200);
        }),
      );
      addTearDown(client.dispose);

      await client.login('user@example.com', 'secret');
      expect(client.isAuthenticated, isTrue);
      final profile = await client.get('accounts/profile/') as Map;
      expect(profile['display_name'], 'Pengguna');
      expect(paths, ['/api/v1/accounts/login/', '/api/v1/accounts/profile/']);
    },
  );

  test('supports PUT, PATCH, DELETE, and multipart requests', () async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'tok-123'});
    final methods = <String>[];
    final client = ApiClient(
      client: MockClient((request) async {
        methods.add(request.method);
        expect(request.headers['Authorization'], 'Token tok-123');
        if (request.method == 'DELETE') {
          return http.Response('', 204);
        }
        return http.Response('{"ok":true}', 200);
      }),
    );
    addTearDown(client.dispose);

    await client.restoreSession();
    expect(await client.put('marketplace/map/saved-places/1/', {'name': 'A'}), {
      'ok': true,
    });
    expect(await client.patch('marketplace/my/products/1/', {'name': 'B'}), {
      'ok': true,
    });
    expect(await client.delete('marketplace/my/products/1/'), isNull);
    expect(
      await client.sendMultipart(
        'POST',
        'marketplace/my/products/',
        fields: {'name': 'Jaket'},
      ),
      {'ok': true},
    );
    expect(methods, ['PUT', 'PATCH', 'DELETE', 'POST']);
  });
}
