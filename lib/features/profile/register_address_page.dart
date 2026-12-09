import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../core/api_client.dart';
import 'auth_live_map.dart';
import 'auth_widgets.dart';
import 'geocoding_service.dart';
import 'login_page.dart';

class RegisterAddressPage extends StatefulWidget {
  const RegisterAddressPage({
    super.key,
    required this.api,
    required this.fullName,
    required this.email,
    required this.password,
  });
  final ApiClient api;
  final String fullName;
  final String email;
  final String password;

  @override
  State<RegisterAddressPage> createState() => _RegisterAddressPageState();
}

class _RegisterAddressPageState extends State<RegisterAddressPage> {
  final _address = TextEditingController();
  final _focus = FocusNode();
  bool _busy = false;
  String? _error;

  // map + dropdown state
  Timer? _debounce;
  int _searchSeq = 0;
  bool _searching = false;
  List<GeoPlace> _results = popularCities;
  LatLng _point = popularCities.first.point; // Jakarta until something is chosen
  double _zoom = 11;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focus.dispose();
    _address.dispose();
    super.dispose();
  }

  void _onAddressChanged(String text) {
    _debounce?.cancel();
    final q = text.trim();
    if (q.isEmpty) {
      _searchSeq++;
      setState(() { _results = popularCities; _searching = false; });
      return;
    }
    // instant local matches while the remote search is pending
    final local = popularCities
        .where((c) => c.label.toLowerCase().contains(q.toLowerCase()))
        .toList();
    setState(() { _results = local; _searching = q.length >= 3; });
    if (q.length < 3) return;
    _debounce = Timer(const Duration(milliseconds: 700), () => _search(q));
  }

  Future<void> _search(String q) async {
    final seq = ++_searchSeq;
    try {
      final found = await searchPlaces(widget.api, q);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _results = found;
        _searching = false;
        if (found.isNotEmpty) {
          // the map follows what is being typed
          _point = found.first.point;
          _zoom = 13;
        }
      });
    } catch (_) {
      if (!mounted || seq != _searchSeq) return;
      setState(() => _searching = false); // keep local matches
    }
  }

  void _pick(GeoPlace p) {
    _debounce?.cancel();
    _searchSeq++;
    _address.text = p.label;
    _address.selection = TextSelection.collapsed(offset: p.label.length);
    FocusScope.of(context).unfocus();
    setState(() {
      _point = p.point;
      _zoom = 14;
      _results = popularCities;
      _searching = false;
      _error = null;
    });
  }

  Future<void> _onMapTap(LatLng p) async {
    setState(() { _point = p; });
    try {
      final place = await reversePlace(widget.api, p);
      if (!mounted || place == null) return;
      _address.text = place.label;
      setState(() => _error = null);
    } catch (_) {
      // keep the typed text if reverse lookup is unavailable
    }
  }

  Widget _dropdown() {
    final typed = _address.text.trim().isNotEmpty;
    final Widget body;
    if (_results.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Text(
          _searching ? 'Mencari lokasi...' : 'Lokasi tidak ditemukan.',
          style: authStyle(size: 12, color: sirkulaMuted),
        ),
      );
    } else {
      body = ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 4),
        physics: const ClampingScrollPhysics(),
        children: [
          if (!typed)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text('Kota populer', style: authStyle(size: 11, color: sirkulaHint)),
            ),
          for (final p in _results)
            InkWell(
              onTap: () => _pick(p),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 18, color: sirkulaMuted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: authStyle(size: 13, color: sirkulaInk),
                          ),
                          if (p.detail.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              p.detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: authStyle(size: 11, color: sirkulaMuted),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }
    return Container(
      margin: const EdgeInsets.only(top: 4),
      constraints: const BoxConstraints(maxHeight: 220),
      decoration: BoxDecoration(
        color: sirkulaCream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sirkulaField),
        boxShadow: const [
          BoxShadow(color: Color(0x1f000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(12), child: body),
    );
  }

  Future<void> _register() async {
    if (_address.text.trim().isEmpty) {
      setState(() => _error = 'Detail alamat wajib diisi.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await widget.api.register(
        fullName: widget.fullName,
        email: widget.email,
        password: widget.password,
        location: _address.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pendaftaran berhasil. Silakan login.')),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => LoginPage(api: widget.api)),
        (route) => route.isFirst,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Pendaftaran gagal. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // y positions below are taken from the "Register Alamat" Figma frame (402 x 874).
    final showDropdown = _focus.hasFocus && (_results.isNotEmpty || _address.text.trim().length >= 3);
    return AuthScaffold(
      cardTop: 181,
      regularWordmark: true,
      children: authFlow(181, [
        AuthItem(256, 30.2, Center(child: sirkulaLogo())),
        AuthItem(
          325.8,
          24,
          Text(
            'Where Do You Live?',
            textAlign: TextAlign.center,
            style: authStyle(size: 24, weight: FontWeight.w600, color: sirkulaInk),
          ),
        ),
        AuthItem(386.2, 191, AuthLiveMap(point: _point, zoom: _zoom, onTap: _onMapTap)),
        AuthItem(
          589.2,
          40,
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthTextField(
                controller: _address,
                focusNode: _focus,
                hint: 'Address Detail',
                icon: AuthIconKind.pin,
                suffix: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _focus.requestFocus(),
                  child: authStaticIcon(AuthIconKind.chevronDown),
                ),
                textInputAction: TextInputAction.done,
                maxLines: 2,
                onChanged: _onAddressChanged,
              ),
              if (showDropdown) _dropdown(),
            ],
          ),
        ),
        if (_error != null) AuthItem(629.2, 0, authErrorText(_error!)),
        AuthItem(
          654.9,
          32,
          authLinkRow(
            prefix: 'Sudah punya akun?',
            link: 'Login.',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => LoginPage(api: widget.api)),
            ),
          ),
        ),
        AuthItem(
          711.2,
          40,
          primaryAuthButton(label: 'Register', busy: _busy, onPressed: _busy ? null : _register),
        ),
      ]),
    );
  }
}
