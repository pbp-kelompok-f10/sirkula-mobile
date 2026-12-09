import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/discovery/discovery_map_canvas.dart';
import 'package:sirkula_mobile/features/discovery/discovery_models.dart';
import 'package:sirkula_mobile/features/discovery/discovery_repository.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_page.dart';

class DiscoveryFilterSelection {
  const DiscoveryFilterSelection({
    required this.radiusKm,
    required this.listingType,
    required this.query,
    this.locationSlug,
    this.latitude,
    this.longitude,
    this.label,
  });

  final double radiusKm;
  final String? listingType;
  final String query;
  final String? locationSlug;
  final double? latitude;
  final double? longitude;
  final String? label;
}

class LocationPickResult {
  const LocationPickResult({
    required this.latitude,
    required this.longitude,
    required this.label,
    this.slug,
    this.useIpFallback = false,
  });

  final double latitude;
  final double longitude;
  final String label;
  final String? slug;
  final bool useIpFallback;
}

class DiscoveryFilterSheet extends StatefulWidget {
  const DiscoveryFilterSheet({
    super.key,
    required this.initialRadiusKm,
    required this.initialListingType,
    required this.initialQuery,
    required this.locationTitle,
    required this.locationSubtitle,
    required this.matchingStoreCount,
    required this.onPickLocation,
  });

  final double initialRadiusKm;
  final String? initialListingType;
  final String initialQuery;
  final String locationTitle;
  final String locationSubtitle;
  final int matchingStoreCount;
  final Future<LocationPickResult?> Function() onPickLocation;

  @override
  State<DiscoveryFilterSheet> createState() => _DiscoveryFilterSheetState();
}

class _DiscoveryFilterSheetState extends State<DiscoveryFilterSheet> {
  late double _radiusKm;
  late String? _listingType;
  late final TextEditingController _queryController;
  LocationPickResult? _pickedLocation;

  @override
  void initState() {
    super.initState();
    _radiusKm = widget.initialRadiusKm;
    _listingType = widget.initialListingType;
    _queryController = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _radiusKm = 3;
      _listingType = null;
      _queryController.clear();
      _pickedLocation = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentTitle = _pickedLocation?.label ?? widget.locationTitle;
    final currentSubtitle = _pickedLocation == null
        ? widget.locationSubtitle
        : 'Titik pencarian diperbarui';
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: DiscoveryPalette.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filter pencarian',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: DiscoveryPalette.heading,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _reset,
                  child: const Text(
                    'Reset',
                    style: TextStyle(
                      color: DiscoveryPalette.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'LOKASI PENCARIAN',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: DiscoveryPalette.muted,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final picked = await widget.onPickLocation();
                if (picked != null && mounted) {
                  setState(() => _pickedLocation = picked);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: DiscoveryPalette.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: DiscoveryPalette.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: DiscoveryPalette.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: DiscoveryPalette.heading,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            currentSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: DiscoveryPalette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: DiscoveryPalette.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Radius pencarian',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: DiscoveryPalette.heading,
                    ),
                  ),
                ),
                Text(
                  '${_radiusKm.round()} km',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: DiscoveryPalette.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final preset in const [1.0, 3.0, 5.0]) ...[
                  Expanded(
                    child: _ChoicePillButton(
                      label: '${preset.toInt()} km',
                      selected: _radiusKm.round() == preset.toInt(),
                      onTap: () => setState(() => _radiusKm = preset),
                    ),
                  ),
                  if (preset != 5.0) const SizedBox(width: 10),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Slider(
              value: _radiusKm.clamp(1, 50),
              min: 1,
              max: 50,
              divisions: 49,
              activeColor: DiscoveryPalette.primary,
              label: '${_radiusKm.round()} km',
              onChanged: (value) => setState(() => _radiusKm = value),
            ),
            const SizedBox(height: 12),
            const Text(
              'Jenis transaksi',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: DiscoveryPalette.heading,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ChoicePillButton(
                    label: 'Semua',
                    selected: _listingType == null,
                    onTap: () => setState(() => _listingType = null),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ChoicePillButton(
                    label: 'Thrift',
                    selected: _listingType == 'thrift',
                    onTap: () => setState(() => _listingType = 'thrift'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ChoicePillButton(
                    label: 'Barter',
                    selected: _listingType == 'barter',
                    onTap: () => setState(() => _listingType = 'barter'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Kata kunci toko atau produk',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: DiscoveryPalette.heading,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _queryController,
              decoration: InputDecoration(
                hintText: 'Contoh: jaket, denim, menteng',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: DiscoveryPalette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: DiscoveryPalette.border),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${widget.matchingStoreCount} toko cocok dengan filter saat ini.',
              style: const TextStyle(
                fontSize: 12,
                color: DiscoveryPalette.muted,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: DiscoveryPalette.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(
                    context,
                    DiscoveryFilterSelection(
                      radiusKm: _radiusKm,
                      listingType: _listingType,
                      query: _queryController.text.trim(),
                      locationSlug: _pickedLocation?.slug,
                      latitude: _pickedLocation?.latitude,
                      longitude: _pickedLocation?.longitude,
                      label: _pickedLocation?.label,
                    ),
                  );
                },
                child: Text(
                  'Tampilkan ${widget.matchingStoreCount} hasil',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoicePillButton extends StatelessWidget {
  const _ChoicePillButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? DiscoveryPalette.primary : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: DiscoveryPalette.primary, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : DiscoveryPalette.primary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LocationSearchSheet extends StatefulWidget {
  const LocationSearchSheet({
    super.key,
    required this.repository,
    required this.predefinedLocations,
    required this.selectedSlug,
  });

  final DiscoveryRepository repository;
  final List<PredefinedLocation> predefinedLocations;
  final String? selectedSlug;

  @override
  State<LocationSearchSheet> createState() => _LocationSearchSheetState();
}

class _LocationSearchSheetState extends State<LocationSearchSheet> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  late List<PredefinedLocation> _predefined;
  List<GeocodePlace> _geocoded = const [];
  bool _searching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _predefined = widget.predefinedLocations;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(value));
  }

  Future<void> _search(String rawQuery) async {
    final query = rawQuery.trim();
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final predefined = await widget.repository.fetchLocations(query: query);
      var geocoded = const <GeocodePlace>[];
      if (query.length >= 3) {
        try {
          geocoded = await widget.repository.geocode(query);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _predefined = predefined;
        _geocoded = geocoded;
        _searching = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: DiscoveryPalette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Pilih lokasi pencarian',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: DiscoveryPalette.heading,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: _onQueryChanged,
                textInputAction: TextInputAction.search,
                onSubmitted: _search,
                decoration: InputDecoration(
                  hintText: 'Cari wilayah JABODETABEK atau alamat...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            _search('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: DiscoveryPalette.border,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: DiscoveryPalette.primary,
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: DiscoveryPalette.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(
                    context,
                    const LocationPickResult(
                      latitude: -6.186486,
                      longitude: 106.834091,
                      label: 'Lokasi Anda',
                      useIpFallback: true,
                    ),
                  );
                },
                icon: const Icon(Icons.my_location, size: 18),
                label: const Text('Gunakan perkiraan lokasi saya'),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _searching
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(child: Text(_error!, textAlign: TextAlign.center))
                    : ListView(
                        children: [
                          if (_predefined.isNotEmpty) ...[
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: Text(
                                'WILAYAH JABODETABEK',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: DiscoveryPalette.muted,
                                ),
                              ),
                            ),
                            for (final loc in _predefined)
                              _LocationCard(
                                title: loc.name,
                                subtitle: loc.address,
                                badge: loc.slug == widget.selectedSlug
                                    ? 'Dipilih'
                                    : loc.regionTypeLabel,
                                selected: loc.slug == widget.selectedSlug,
                                onTap: () => Navigator.pop(
                                  context,
                                  LocationPickResult(
                                    latitude: loc.latitude,
                                    longitude: loc.longitude,
                                    label: loc.name,
                                    slug: loc.slug,
                                  ),
                                ),
                              ),
                          ],
                          if (_geocoded.isNotEmpty) ...[
                            const Padding(
                              padding: EdgeInsets.only(top: 12, bottom: 8),
                              child: Text(
                                'HASIL PENCARIAN ALAMAT',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: DiscoveryPalette.muted,
                                ),
                              ),
                            ),
                            for (final place in _geocoded)
                              _LocationCard(
                                title: place.label,
                                subtitle:
                                    '${place.latitude.toStringAsFixed(4)}, ${place.longitude.toStringAsFixed(4)}',
                                badge: 'Alamat',
                                selected: false,
                                onTap: () => Navigator.pop(
                                  context,
                                  LocationPickResult(
                                    latitude: place.latitude,
                                    longitude: place.longitude,
                                    label: place.label,
                                  ),
                                ),
                              ),
                          ],
                          if (_predefined.isEmpty && _geocoded.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 28),
                              child: Center(
                                child: Text(
                                  'Tidak ada lokasi yang sesuai dengan pencarian.',
                                  style: TextStyle(
                                    color: DiscoveryPalette.muted,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? DiscoveryPalette.mintSurface : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected
                ? DiscoveryPalette.primary
                : DiscoveryPalette.border,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: DiscoveryPalette.heading,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: DiscoveryPalette.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? DiscoveryPalette.primary
                        : DiscoveryPalette.mintSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : DiscoveryPalette.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SavedPlaceFormSheet extends StatefulWidget {
  const SavedPlaceFormSheet({
    super.key,
    required this.repository,
    required this.latitude,
    required this.longitude,
    required this.initialAddress,
    this.existing,
  });

  final DiscoveryRepository repository;
  final double latitude;
  final double longitude;
  final String initialAddress;
  final SavedPlace? existing;

  @override
  State<SavedPlaceFormSheet> createState() => _SavedPlaceFormSheetState();
}

class _SavedPlaceFormSheetState extends State<SavedPlaceFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _notesController;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _addressController = TextEditingController(
      text: widget.existing?.addressLabel ?? widget.initialAddress,
    );
    _notesController = TextEditingController(
      text: widget.existing?.notes ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final place = widget.existing == null
          ? await widget.repository.createSavedPlace(
              name: _nameController.text,
              addressLabel: _addressController.text,
              notes: _notesController.text,
              latitude: widget.latitude,
              longitude: widget.longitude,
            )
          : await widget.repository.updateSavedPlace(
              id: widget.existing!.id,
              name: _nameController.text,
              addressLabel: _addressController.text,
              notes: _notesController.text,
              latitude: widget.existing!.latitude,
              longitude: widget.existing!.longitude,
            );
      if (!mounted) return;
      Navigator.pop(context, place);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing ? 'Edit tempat tersimpan' : 'Simpan tempat',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: DiscoveryPalette.heading,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Koordinat: ${widget.latitude.toStringAsFixed(2)}, ${widget.longitude.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: DiscoveryPalette.muted,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Nama tempat',
                  hintText: 'Contoh: Kampus UI, Rumah',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama tempat wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                maxLength: 255,
                decoration: const InputDecoration(
                  labelText: 'Label alamat',
                  hintText: 'Contoh: Jl. Margonda Raya, Depok',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Label alamat wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'Patokan atau detail tambahan',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: DiscoveryPalette.primary,
                      ),
                      onPressed: _saving ? null : _submit,
                      child: Text(
                        _saving
                            ? 'Menyimpan...'
                            : isEditing
                            ? 'Simpan perubahan'
                            : 'Simpan tempat',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showStoreDetailSheet(
  BuildContext context, {
  required MapStore store,
  required List<MapListing> storeListings,
  required VoidCallback onFocusMap,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              store.name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: DiscoveryPalette.heading,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${store.distanceKm.toStringAsFixed(1)} km • ${store.estimatedMinutes} menit',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: DiscoveryPalette.primary,
              ),
            ),
            if (store.address.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 18,
                    color: DiscoveryPalette.muted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      store.address,
                      style: const TextStyle(color: DiscoveryPalette.heading),
                    ),
                  ),
                ],
              ),
            ],
            if (store.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                store.description,
                style: const TextStyle(color: DiscoveryPalette.muted),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: DiscoveryPalette.primary,
                  side: const BorderSide(color: DiscoveryPalette.primary),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  onFocusMap();
                },
                icon: const Icon(Icons.center_focus_strong_outlined, size: 18),
                label: const Text('Pusatkan di peta'),
              ),
            ),
            if (storeListings.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Produk di toko ini (${storeListings.length})',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: DiscoveryPalette.heading,
                ),
              ),
              const SizedBox(height: 8),
              for (final listing in storeListings)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.checkroom_outlined,
                    color: DiscoveryPalette.primary,
                  ),
                  title: Text(listing.title),
                  subtitle: Text(listing.listingTypeLabel),
                  trailing: Text(
                    listing.price == null
                        ? 'Barter'
                        : formatDiscoveryRupiah(listing.price!),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: DiscoveryPalette.primary,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    ),
  );
}

void showListingDetailSheet(
  BuildContext context, {
  required ApiClient api,
  required MapListing listing,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: DiscoveryPalette.mintSurface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                listing.listingTypeLabel,
                style: const TextStyle(
                  color: DiscoveryPalette.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              listing.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: DiscoveryPalette.heading,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              listing.price == null
                  ? 'Tukar barang'
                  : formatDiscoveryRupiah(listing.price!),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: DiscoveryPalette.primary,
              ),
            ),
            if (listing.imageUrl.isNotEmpty) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: Image.network(
                    Uri.parse(api.baseUrl).resolve(listing.imageUrl).toString(),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: DiscoveryPalette.mintSurface,
                      child: const Icon(
                        Icons.checkroom_outlined,
                        size: 40,
                        color: DiscoveryPalette.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              '${listing.storeName} • ${listing.distanceKm.toStringAsFixed(1)} km',
              style: const TextStyle(
                fontSize: 13,
                color: DiscoveryPalette.muted,
              ),
            ),
            if (listing.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                listing.description,
                style: const TextStyle(
                  fontSize: 14,
                  color: DiscoveryPalette.heading,
                ),
              ),
            ],
            const SizedBox(height: 16),
            // Listing peta terpisah dari produk Marketplace; cari yang serupa.
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  final navigator = Navigator.of(context);
                  navigator.pop();
                  navigator.push(
                    MaterialPageRoute<void>(
                      builder: (_) => MarketplacePage(
                        api: api,
                        initialQuery: listing.title,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.storefront_outlined, size: 18),
                label: const Text('Cari di Marketplace'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

String formatDiscoveryRupiah(double value) {
  final rounded = value.round().toString();
  final formatted = rounded.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp $formatted';
}
