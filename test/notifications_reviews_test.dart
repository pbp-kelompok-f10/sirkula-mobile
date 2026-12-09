import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/profile/reviews_page.dart';
import 'package:sirkula_mobile/features/transactions/notifications_page.dart';
import 'package:sirkula_mobile/features/transactions/order_detail_page.dart';

class _Api extends ApiClient {
  final calls = <String>[];
  final reviews = <Map<String, dynamic>>[
    {
      'id': 1,
      'author': 'nadia',
      'content': 'Aplikasinya membantu sekali.',
      'like_count': 2,
      'liked': false,
    },
  ];

  @override
  bool get isAuthenticated => true;

  @override
  Future<String?> currentUsername() async => 'budi';

  @override
  Future<dynamic> get(String path) async {
    calls.add('GET:$path');
    return switch (path) {
      'transactions/notifications/' => [
        {
          'id': 7,
          'order': 3,
          'message': 'Status order SRK-3 berubah menjadi Dikonfirmasi.',
          'is_read': false,
          'created_at': '2026-12-01T10:00:00Z',
        },
      ],
      'core/reviews/' => reviews,
      _ => <String, dynamic>{'id': 3, 'items': [], 'status_history': []},
    };
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    calls.add('POST:$path');
    if (path == 'core/reviews/') {
      reviews.insert(0, {
        'id': 2,
        'author': 'budi',
        'content': data['content'],
        'like_count': 0,
        'liked': false,
      });
    }
    return <String, dynamic>{};
  }

  @override
  Future<dynamic> put(String path, Map<String, dynamic> data) async {
    calls.add('PUT:$path');
    return {'liked': true, 'like_count': 3};
  }
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => page)),
            child: const Text('buka'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('notifications mark as read and open the order', (tester) async {
    final api = _Api();
    addTearDown(api.dispose);
    await _pump(tester, NotificationsPage(api: api));

    await tester.tap(find.textContaining('SRK-3'));
    await tester.pumpAndSettle();

    expect(api.calls, contains('POST:transactions/notifications/7/read/'));
    expect(find.byType(OrderDetailPage), findsOneWidget);
  });

  testWidgets('reviews can be liked and written', (tester) async {
    final api = _Api();
    addTearDown(api.dispose);
    await _pump(tester, ReviewsPage(api: api));

    expect(find.text('Aplikasinya membantu sekali.'), findsOneWidget);
    await tester.tap(find.byTooltip('Suka'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('PUT:core/reviews/1/like/'));
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.text('Tulis ulasan').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pendek');
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();
    expect(find.text('Ulasan minimal 10 karakter.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Barter jadi gampang!');
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('POST:core/reviews/'));
    expect(find.text('Ubah ulasanku'), findsOneWidget);
    expect(find.text('@budi (kamu)'), findsOneWidget);
  });
}
