import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/discovery/discovery_map_canvas.dart';
import 'package:sirkula_mobile/features/discovery/discovery_models.dart';
import 'package:sirkula_mobile/features/discovery/discovery_repository.dart';
import 'package:sirkula_mobile/features/discovery/discovery_sheets.dart';

class DiscoveryPage extends StatefulWidget {
  const DiscoveryPage({super.key, required this.api, this.showMapTiles = true});

  final ApiClient api;
  final bool showMapTiles;

  @override
  State<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends State<DiscoveryPage> {
  late final DiscoveryRepository _repository;
  final MapController _mapController = MapController();

  List<PredefinedLocation> _locations = const [];
  List<SavedPlace> _savedPlaces = const [];
  NearbyResult? _nearby;
  MapCenter _center = const MapCenter(
    latitude: -6.186486,
    longitude: 106.834091,
    label: 'Jakarta Pusat',
    source: 'predefined',
  );
  String? _selectedLocationSlug;
  String? _listingType;
  String _query = '';
  double _radiusKm = 3;
  int? _selectedStoreId;
  final Set<int> _favoriteListingIds = <int>{};
  bool _loading = true;
  bool _loadingSavedPlaces = false;
  String? _statusMessage;
  Object? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _repository = DiscoveryRepository(widget.api);
    widget.api.addListener(_onAuthChanged);
    _initialize();
  }

  @override
  void dispose() {
    widget.api.removeListener(_onAuthChanged);
    _mapController.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    if (widget.api.isAuthenticated) {
      _loadSavedPlaces();
    } else {
      setState(() => _savedPlaces = const []);
    }
  }

  Future<void> _initialize() async {
    await Future.wait([
      _loadLocations(),
      if (widget.api.isAuthenticated) _loadSavedPlaces(),
    ]);
  }

  Future<void> _loadLocations() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final locations = await _repository.fetchLocations();
      if (!mounted) return;
      setState(() {
        _locations = locations;
        if (_selectedLocationSlug == null && locations.isNotEmpty) {
          final first = locations.first;
          _selectedLocationSlug = first.slug;
          _center = MapCenter(
            latitude: first.latitude,
            longitude: first.longitude,
            label: first.name,
            source: 'predefined',
          );
        }
      });
      await _loadNearby();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _loadNearby({bool useIpFallback = false}) async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
      _statusMessage = 'Memperbarui hasil terdekat...';
    });
    try {
      final result = await _repository.fetchNearby(
        radiusKm: _radiusKm,
        locationSlug: useIpFallback ? null : _selectedLocationSlug,
        latitude: useIpFallback ? null : _center.latitude,
        longitude: useIpFallback ? null : _center.longitude,
        label: useIpFallback ? null : _center.label,
        query: _query,
        listingType: _listingType,
        useIpFallback: useIpFallback,
      );
      if (!mounted || requestId != _requestId) return;
      final nextSelectedStore =
          result.stores.any((s) => s.id == _selectedStoreId)
          ? _selectedStoreId
          : (result.stores.isNotEmpty ? result.stores.first.id : null);
      setState(() {
        _nearby = result;
        _center = result.center;
        _selectedStoreId = nextSelectedStore;
        _loading = false;
        _statusMessage =
            'Menampilkan ${result.listings.length} produk dan ${result.stores.length} toko di sekitar ${result.center.label}.';
      });
      _moveCamera(result.center.latitude, result.center.longitude);
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error;
        _loading = false;
        _statusMessage = error.toString();
      });
    }
  }

  Future<void> _loadSavedPlaces() async {
    if (!widget.api.isAuthenticated) return;
    setState(() => _loadingSavedPlaces = true);
    try {
      final places = await _repository.fetchSavedPlaces();
      if (!mounted) return;
      setState(() {
        _savedPlaces = places;
        _loadingSavedPlaces = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingSavedPlaces = false);
    }
  }

  void _moveCamera(double latitude, double longitude, {double? zoom}) {
    try {
      final currentZoom = zoom ?? _mapController.camera.zoom;
      _mapController.move(LatLng(latitude, longitude), currentZoom);
    } catch (_) {}
  }

  Future<void> _onMapTap(double latitude, double longitude) async {
    setState(() {
      _selectedLocationSlug = null;
      _statusMessage = 'Mencari alamat titik yang dipilih...';
    });
    String label = 'Lokasi dipilih';
    try {
      label = await _repository.reverseGeocode(latitude, longitude);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _center = MapCenter(
        latitude: latitude,
        longitude: longitude,
        label: label,
        source: 'coordinates',
      );
    });
    _moveCamera(latitude, longitude, zoom: 14);
    await _loadNearby();
  }

  Future<LocationPickResult?> _openLocationSearchSheet() {
    return showModalBottomSheet<LocationPickResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => LocationSearchSheet(
        repository: _repository,
        predefinedLocations: _locations,
        selectedSlug: _selectedLocationSlug,
      ),
    );
  }

  Future<void> _pickLocationAndReload() async {
    final picked = await _openLocationSearchSheet();
    if (picked == null || !mounted) return;
    if (picked.useIpFallback) {
      setState(() => _selectedLocationSlug = null);
      await _loadNearby(useIpFallback: true);
      return;
    }
    setState(() {
      _selectedLocationSlug = picked.slug;
      _center = MapCenter(
        latitude: picked.latitude,
        longitude: picked.longitude,
        label: picked.label,
        source: picked.slug != null ? 'predefined' : 'coordinates',
      );
    });
    _moveCamera(picked.latitude, picked.longitude, zoom: 13);
    await _loadNearby();
  }

  Future<void> _openFilterSheet() async {
    final result = await showModalBottomSheet<DiscoveryFilterSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DiscoveryFilterSheet(
        initialRadiusKm: _radiusKm,
        initialListingType: _listingType,
        initialQuery: _query,
        locationTitle: _center.label,
        locationSubtitle:
            '${_center.latitude.toStringAsFixed(3)}, ${_center.longitude.toStringAsFixed(3)}',
        matchingStoreCount: _filteredStores.length,
        onPickLocation: _openLocationSearchSheet,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _radiusKm = result.radiusKm;
      _listingType = result.listingType;
      _query = result.query;
      if (result.label != null &&
          result.latitude != null &&
          result.longitude != null) {
        _selectedLocationSlug = result.locationSlug;
        _center = MapCenter(
          latitude: result.latitude!,
          longitude: result.longitude!,
          label: result.label!,
          source: result.locationSlug != null ? 'predefined' : 'coordinates',
        );
      }
    });
    await _loadNearby();
  }

  Future<void> _openSavedPlaceForm({SavedPlace? existing}) async {
    if (!widget.api.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login diperlukan untuk menyimpan tempat.'),
        ),
      );
      return;
    }
    if (existing == null && _savedPlaces.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimal 3 tempat tersimpan per akun.')),
      );
      return;
    }
    final saved = await showModalBottomSheet<SavedPlace>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SavedPlaceFormSheet(
        repository: _repository,
        latitude: existing?.latitude ?? _center.latitude,
        longitude: existing?.longitude ?? _center.longitude,
        initialAddress: existing?.addressLabel ?? _center.label,
        existing: existing,
      ),
    );
    if (saved == null || !mounted) return;
    await _loadSavedPlaces();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          existing == null
              ? 'Titik berhasil disimpan.'
              : 'Tempat tersimpan berhasil diperbarui.',
        ),
      ),
    );
  }

  Future<void> _deleteSavedPlace(SavedPlace place) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus tempat tersimpan?'),
        content: Text('Hapus "${place.name}" dari daftar tempat tersimpan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _repository.deleteSavedPlace(place.id);
      await _loadSavedPlaces();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tempat tersimpan berhasil dihapus.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _focusSavedPlace(SavedPlace place) async {
    setState(() {
      _selectedLocationSlug = null;
      _center = MapCenter(
        latitude: place.latitude,
        longitude: place.longitude,
        label: place.name,
        source: 'saved_place',
      );
    });
    _moveCamera(place.latitude, place.longitude, zoom: 14);
    await _loadNearby();
  }

  List<MapListing> get _filteredListings {
    final all = _nearby?.listings ?? const <MapListing>[];
    if (_listingType == null) return all;
    return all
        .where(
          (item) =>
              item.listingType.toLowerCase() == _listingType!.toLowerCase(),
        )
        .toList();
  }

  List<MapStore> get _filteredStores {
    final all = _nearby?.stores ?? const <MapStore>[];
    if (_listingType == null) return all;
    final matchingStoreIds = _filteredListings.map((e) => e.storeId).toSet();
    if (matchingStoreIds.isEmpty) return all;
    final filtered = all.where((s) => matchingStoreIds.contains(s.id)).toList();
    return filtered.isEmpty ? all : filtered;
  }

  int get _activeFilterCount {
    var count = 0;
    if (_radiusKm.round() != 3) count++;
    if (_listingType != null) count++;
    if (_query.isNotEmpty) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final stores = _filteredStores;
    final listings = _filteredListings;
    final filterCount = _activeFilterCount;

    return Scaffold(
      backgroundColor: DiscoveryPalette.background,
      body: RefreshIndicator(
        onRefresh: () => _loadNearby(),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Jelajahi Peta',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: DiscoveryPalette.heading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Cari barang baik di dekatmu.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: DiscoveryPalette.subtitle,
                      ),
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      key: const Key('discovery-location-picker'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: _pickLocationAndReload,
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: DiscoveryPalette.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.search,
                              size: 20,
                              color: DiscoveryPalette.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _center.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: DiscoveryPalette.heading,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down,
                              color: DiscoveryPalette.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _QuickFilterChip(
                            label: 'Semua',
                            selected: _listingType == null,
                            onTap: () {
                              if (_listingType != null) {
                                setState(() => _listingType = null);
                                _loadNearby();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _QuickFilterChip(
                            label: 'Thrift',
                            selected: _listingType == 'thrift',
                            onTap: () {
                              setState(() => _listingType = 'thrift');
                              _loadNearby();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _QuickFilterChip(
                            label: 'Barter',
                            selected: _listingType == 'barter',
                            onTap: () {
                              setState(() => _listingType = 'barter');
                              _loadNearby();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: _QuickFilterChip(
                            key: const Key('discovery-filter-button'),
                            label: filterCount > 0
                                ? 'Filter  $filterCount'
                                : 'Filter',
                            selected: false,
                            onTap: _openFilterSheet,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 330,
                child: DiscoveryMapCanvas(
                  mapController: _mapController,
                  center: _center,
                  radiusKm: _radiusKm,
                  stores: stores,
                  savedPlaces: _savedPlaces,
                  selectedStoreId: _selectedStoreId,
                  onMapTap: _onMapTap,
                  onStoreTap: (store) {
                    setState(() => _selectedStoreId = store.id);
                    _moveCamera(store.latitude, store.longitude, zoom: 14);
                  },
                  onSavedPlaceTap: _focusSavedPlace,
                  onLocateTap: () => _loadNearby(useIpFallback: true),
                  onSavePinTap: () => _openSavedPlaceForm(),
                  isAuthenticated: widget.api.isAuthenticated,
                  showTiles: widget.showMapTiles,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                transform: Matrix4.translationValues(0, -16, 0),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
                    const SizedBox(height: 16),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_error != null)
                      _buildErrorState()
                    else ...[
                      Text(
                        '${stores.length} toko di sekitarmu',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: DiscoveryPalette.heading,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Radius ${_radiusKm.round()} km · ${_center.label}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: DiscoveryPalette.muted,
                        ),
                      ),
                      if (_statusMessage != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _statusMessage!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: DiscoveryPalette.muted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (stores.isEmpty)
                        const _EmptyBox(
                          message: 'Belum ada toko di dalam radius ini.',
                        )
                      else
                        for (var i = 0; i < stores.length; i++)
                          _buildStoreRow(stores[i], i + 1, listings),
                      const SizedBox(height: 22),
                      _buildSavedPlacesSection(),
                      const SizedBox(height: 22),
                      _buildNearbyListingsSection(listings),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          Text(
            'Lokasi dan hasil tidak dapat dimuat: $_error',
            textAlign: TextAlign.center,
            style: const TextStyle(color: DiscoveryPalette.heading),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: _locations.isEmpty ? _loadLocations : _loadNearby,
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreRow(
    MapStore store,
    int rank,
    List<MapListing> allListings,
  ) {
    final isSelected = _selectedStoreId == store.id;
    final storeListings = allListings
        .where((item) => item.storeId == store.id)
        .toList();
    if (isSelected) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: DiscoveryPalette.mintSurface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: DiscoveryPalette.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$rank',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: DiscoveryPalette.heading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${store.distanceKm.toStringAsFixed(1)} km • ${store.estimatedMinutes} menit',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: DiscoveryPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: DiscoveryPalette.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  minimumSize: const Size(68, 34),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => showStoreDetailSheet(
                  context,
                  store: store,
                  storeListings: storeListings,
                  onFocusMap: () =>
                      _moveCamera(store.latitude, store.longitude, zoom: 15),
                ),
                child: const Text('Lihat', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ),
      );
    }
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        setState(() => _selectedStoreId = store.id);
        _moveCamera(store.latitude, store.longitude, zoom: 14);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: DiscoveryPalette.mintSurface,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$rank',
                style: const TextStyle(
                  color: DiscoveryPalette.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: DiscoveryPalette.heading,
                    ),
                  ),
                  Text(
                    '${store.distanceKm.toStringAsFixed(1)} km • ${store.estimatedMinutes} menit',
                    style: const TextStyle(
                      fontSize: 11,
                      color: DiscoveryPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.chevron_right,
                color: DiscoveryPalette.primary,
              ),
              onPressed: () => showStoreDetailSheet(
                context,
                store: store,
                storeListings: storeListings,
                onFocusMap: () =>
                    _moveCamera(store.latitude, store.longitude, zoom: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedPlacesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Tempat tersimpan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: DiscoveryPalette.heading,
                ),
              ),
            ),
            Text(
              '${_savedPlaces.length}/3 tempat',
              style: const TextStyle(
                fontSize: 12,
                color: DiscoveryPalette.muted,
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () => _openSavedPlaceForm(),
              icon: const Icon(Icons.add_location_alt_outlined, size: 16),
              label: const Text('Simpan'),
              style: TextButton.styleFrom(
                foregroundColor: DiscoveryPalette.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (!widget.api.isAuthenticated)
          const _EmptyBox(
            message:
                'Login diperlukan untuk menyimpan dan mengelola pin pribadi.',
          )
        else if (_loadingSavedPlaces)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_savedPlaces.isEmpty)
          const _EmptyBox(
            message:
                'Belum ada tempat tersimpan. Ketuk peta lalu pilih Simpan.',
          )
        else
          for (final place in _savedPlaces)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: DiscoveryPalette.background,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: DiscoveryPalette.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  onTap: () => _focusSavedPlace(place),
                  leading: const Icon(
                    Icons.bookmark_outline,
                    color: DiscoveryPalette.primary,
                  ),
                  title: Text(
                    place.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: DiscoveryPalette.heading,
                    ),
                  ),
                  subtitle: Text(
                    place.addressLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: DiscoveryPalette.muted,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit ${place.name}',
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: DiscoveryPalette.primary,
                        ),
                        onPressed: () => _openSavedPlaceForm(existing: place),
                      ),
                      IconButton(
                        tooltip: 'Hapus ${place.name}',
                        icon: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        onPressed: () => _deleteSavedPlace(place),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildNearbyListingsSection(List<MapListing> listings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Produk di sekitarmu',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: DiscoveryPalette.heading,
                ),
              ),
            ),
            Text(
              '${listings.length} produk',
              style: const TextStyle(
                fontSize: 12,
                color: DiscoveryPalette.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (listings.isEmpty)
          const _EmptyBox(message: 'Belum ada produk di dalam radius ini.')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.72,
            ),
            itemCount: listings.length,
            itemBuilder: (context, index) {
              final item = listings[index];
              final isFav = _favoriteListingIds.contains(item.id);
              return Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: DiscoveryPalette.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => showListingDetailSheet(
                    context,
                    api: widget.api,
                    listing: item,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (item.imageUrl.isNotEmpty)
                              Image.network(
                                Uri.parse(widget.api.baseUrl)
                                    .resolve(item.imageUrl)
                                    .toString(),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _listingPlaceholder(),
                              )
                            else
                              _listingPlaceholder(),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Material(
                                color: Colors.white.withValues(alpha: 0.9),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () {
                                    setState(() {
                                      if (isFav) {
                                        _favoriteListingIds.remove(item.id);
                                      } else {
                                        _favoriteListingIds.add(item.id);
                                      }
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Icon(
                                      isFav
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      size: 16,
                                      color: DiscoveryPalette.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: DiscoveryPalette.mintSurface,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.listingTypeLabel,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: DiscoveryPalette.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: DiscoveryPalette.heading,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.price == null
                                  ? 'Tukar barang'
                                  : formatDiscoveryRupiah(item.price!),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: DiscoveryPalette.primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.storeName} (${item.distanceKm.toStringAsFixed(1)} km)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: DiscoveryPalette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _listingPlaceholder() {
    return Container(
      color: DiscoveryPalette.mintSurface,
      child: const Center(
        child: Icon(
          Icons.checkroom_outlined,
          size: 36,
          color: DiscoveryPalette.primary,
        ),
      ),
    );
  }
}

class _QuickFilterChip extends StatelessWidget {
  const _QuickFilterChip({
    super.key,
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
        borderRadius: BorderRadius.circular(11),
        side: const BorderSide(color: DiscoveryPalette.primary, width: 1.8),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? Colors.white : DiscoveryPalette.primary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DiscoveryPalette.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: DiscoveryPalette.border),
      ),
      child: Text(
        message,
        style: const TextStyle(fontSize: 12.5, color: DiscoveryPalette.muted),
      ),
    );
  }
}
