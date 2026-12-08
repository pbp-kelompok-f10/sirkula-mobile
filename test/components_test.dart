import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: SirkulaTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('SirkulaButton runs its action and disables when null', (
    tester,
  ) async {
    var taps = 0;
    await _pump(
      tester,
      Column(
        children: [
          SirkulaButton(label: 'Login', onPressed: () => taps++),
          const SirkulaButton(label: 'Nonaktif', onPressed: null),
          SirkulaButton.secondary(label: 'Register', onPressed: () => taps++),
          SirkulaButton(
            label: 'Proses',
            onPressed: () => taps++,
            loading: true,
          ),
        ],
      ),
    );
    await tester.tap(find.text('Login'));
    await tester.tap(find.text('Nonaktif'));
    await tester.tap(find.text('Register'));
    await tester.tap(find.text('Proses'));
    expect(taps, 2);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('SirkulaTextField shows errors and toggles password', (
    tester,
  ) async {
    await _pump(
      tester,
      const Column(
        children: [
          SirkulaTextField(
            label: 'Email',
            hintText: 'Email',
            prefixIcon: Icons.mail_outline,
            errorText: 'Email wajib diisi',
          ),
          SirkulaTextField(hintText: 'Password', obscure: true),
        ],
      ),
    );
    expect(find.text('Email wajib diisi'), findsOneWidget);
    TextField password() =>
        tester.widget<TextField>(find.byType(TextField).last);
    expect(password().obscureText, isTrue);
    await tester.tap(find.byTooltip('Tampilkan password'));
    await tester.pump();
    expect(password().obscureText, isFalse);
  });

  testWidgets('checkbox, chips and tags respond to taps', (tester) async {
    var remember = false;
    var selected = 'a';
    await _pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => Column(
          children: [
            SirkulaCheckbox(
              value: remember,
              label: 'Ingat Saya',
              onChanged: (v) => setState(() => remember = v),
            ),
            FilterChips<String>(
              options: const {'a': 'Semua', 'b': 'Barter'},
              selected: selected,
              onSelected: (v) => setState(() => selected = v),
            ),
            const SirkulaTag('Thrift'),
            const UserAvatar(name: 'zayyan'),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Ingat Saya'));
    await tester.tap(find.text('Barter'));
    await tester.pump();
    expect(remember, isTrue);
    expect(selected, 'b');
    expect(find.text('Thrift'), findsOneWidget);
    expect(find.text('Z'), findsOneWidget);
  });

  testWidgets('ProductCard shows thrift price and barter label', (
    tester,
  ) async {
    final api = ApiClient();
    addTearDown(api.dispose);
    await _pump(
      tester,
      SizedBox(
        height: 300,
        child: Row(
          children: [
            Expanded(
              child: ProductCard(
                api: api,
                product: const {
                  'name': 'Kemeja',
                  'listing_type': 'THRIFT',
                  'price': '1250000',
                  'location': 'Depok',
                },
              ),
            ),
            Expanded(
              child: ProductCard(
                api: api,
                product: const {'name': 'Jaket', 'listing_type': 'BARTER'},
              ),
            ),
          ],
        ),
      ),
    );
    expect(find.text('Rp 1.250.000'), findsOneWidget);
    // Kartu barter hanya punya label, tanpa harga.
    expect(find.text('Barter'), findsOneWidget);
    expect(find.textContaining('Rp'), findsOneWidget);
    expect(find.text('Depok'), findsOneWidget);
    expect(formatRupiah(null), 'Harga tidak dicantumkan');
  });

  testWidgets('state views and section header', (tester) async {
    var retried = false;
    var seeAll = false;
    await _pump(
      tester,
      Column(
        children: [
          SectionHeader(
            title: 'Thrift Terdekat',
            onSeeAll: () => seeAll = true,
          ),
          const SizedBox(
            height: 200,
            child: EmptyView(message: 'Belum ada produk.'),
          ),
          SizedBox(
            height: 260,
            child: ErrorView(message: 'Gagal', onRetry: () => retried = true),
          ),
        ],
      ),
    );
    await tester.tap(find.text('Lihat Semua'));
    await tester.tap(find.text('Coba lagi'));
    expect(seeAll, isTrue);
    expect(retried, isTrue);
    expect(find.text('Belum ada produk.'), findsOneWidget);
  });

  testWidgets('SirkulaBottomNav reports the tapped tab', (tester) async {
    var index = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: SirkulaTheme.light,
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            bottomNavigationBar: SirkulaBottomNav(
              items: const [
                SirkulaNavItem(label: 'Home', icon: Icons.home_outlined),
                SirkulaNavItem(label: 'Profil', icon: Icons.person_outline),
              ],
              currentIndex: index,
              onTap: (i) => setState(() => index = i),
            ),
          ),
        ),
      ),
    );
    double labelOpacity(String label) => tester
        .widget<Opacity>(
          find.ancestor(of: find.text(label), matching: find.byType(Opacity)),
        )
        .opacity;

    expect(labelOpacity('Home'), 1);
    expect(labelOpacity('Profil'), 0);

    await tester.tap(find.byTooltip('Profil'));
    await tester.pump();
    // Di tengah animasi indikator sedang bergeser, bukan langsung pindah.
    await tester.pump(const Duration(milliseconds: 190));
    expect(index, 1);
    expect(labelOpacity('Home'), lessThan(1));
    expect(labelOpacity('Home') + labelOpacity('Profil'), lessThan(2));

    await tester.pumpAndSettle();
    expect(labelOpacity('Home'), 0);
    expect(labelOpacity('Profil'), 1);
  });

  testWidgets('AuthLayout and SirkulaPage render their slots', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SirkulaTheme.light,
        home: const AuthLayout(
          title: 'Welcome Back!',
          subtitle: 'Login to Continue',
          children: [SirkulaTextField(hintText: 'Email')],
        ),
      ),
    );
    expect(find.text('Sirkula.'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Login to Continue'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: SirkulaTheme.light,
        home: SirkulaPage(
          header: const SirkulaHeader(title: 'Keranjang', showBack: true),
          body: const Text('Isi'),
          bottom: SirkulaButton(label: 'Checkout', onPressed: () {}),
        ),
      ),
    );
    expect(find.text('Keranjang'), findsOneWidget);
    expect(find.byTooltip('Kembali'), findsOneWidget);
    expect(find.text('Isi'), findsOneWidget);
    expect(find.text('Checkout'), findsOneWidget);
  });
}
