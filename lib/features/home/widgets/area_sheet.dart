import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';

/// Membuka daftar area dari lokasi Discovery Map.
/// Mengembalikan nama area, string kosong untuk "Semua area", atau null
/// bila ditutup tanpa memilih.
Future<String?> showAreaSheet(
  BuildContext context, {
  required ApiClient api,
  required String current,
}) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (_) => _AreaSheet(api: api, current: current),
  );
}

class _AreaSheet extends StatefulWidget {
  const _AreaSheet({required this.api, required this.current});

  final ApiClient api;
  final String current;

  @override
  State<_AreaSheet> createState() => _AreaSheetState();
}

class _AreaSheetState extends State<_AreaSheet> {
  List<dynamic>? _locations;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final data = await widget.api.get('marketplace/map/locations/');
      final items = data is List ? data : (data as Map)['results'] as List;
      if (mounted) setState(() => _locations = items);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locations = _locations;
    Widget tile(
      String value,
      String title, {
      String? subtitle,
      IconData? icon,
    }) {
      final selected = widget.current == value;
      return ListTile(
        leading: Icon(
          icon ?? Icons.location_on_outlined,
          color: selected ? SirkulaColors.primary : SirkulaColors.textMuted,
        ),
        title: Text(title),
        subtitle: subtitle == null || subtitle.isEmpty ? null : Text(subtitle),
        selected: selected,
        selectedColor: SirkulaColors.primary,
        trailing: selected ? const Icon(Icons.check) : null,
        onTap: () => Navigator.pop(context, value),
      );
    }

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                SirkulaSpacing.page,
                0,
                SirkulaSpacing.page,
                SirkulaSpacing.sm,
              ),
              child: Text(
                'Pilih area',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: _error != null
                  ? ErrorView(
                      message: 'Daftar area tidak dapat dimuat.',
                      onRetry: _load,
                    )
                  : locations == null
                  ? const LoadingView()
                  : ListView(
                      children: [
                        tile('', 'Semua area', icon: Icons.public),
                        for (final location in locations)
                          tile(
                            '${location['name']}',
                            '${location['name']}',
                            subtitle: '${location['address'] ?? ''}',
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
