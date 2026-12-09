import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_models.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_repository.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_widgets.dart';

class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, required this.api, this.existing});

  final ApiClient api;
  final MarketplaceProduct? existing;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final MarketplaceRepository _repository;

  late String _listingType;
  late bool _isAvailable;
  late final TextEditingController _name;
  late final TextEditingController _brand;
  late final TextEditingController _size;
  late final TextEditingController _price;
  late final TextEditingController _location;
  late final TextEditingController _usageDuration;
  late final TextEditingController _barterReason;
  late final TextEditingController _barterWanted;
  late final TextEditingController _description;

  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  List<ProductGalleryImage> _gallery = const [];
  bool _saving = false;
  bool _uploadingGallery = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = MarketplaceRepository(widget.api);
    final existing = widget.existing;
    _listingType = existing?.listingType ?? 'THRIFT';
    _isAvailable = existing?.isAvailable ?? true;
    _name = TextEditingController(text: existing?.name ?? '');
    _brand = TextEditingController(text: existing?.brand ?? '');
    _size = TextEditingController(text: existing?.size ?? '');
    _price = TextEditingController(
      text: existing != null ? existing.price.round().toString() : '',
    );
    _location = TextEditingController(text: existing?.location ?? '');
    _usageDuration = TextEditingController(text: existing?.usageDuration ?? '');
    _barterReason = TextEditingController(text: existing?.barterReason ?? '');
    _barterWanted = TextEditingController(text: existing?.barterWanted ?? '');
    _description = TextEditingController(text: existing?.description ?? '');
    _gallery = List<ProductGalleryImage>.from(existing?.gallery ?? const []);
  }

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _size.dispose();
    _price.dispose();
    _location.dispose();
    _usageDuration.dispose();
    _barterReason.dispose();
    _barterWanted.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickPrimaryImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _selectedImageBytes = bytes;
      _selectedImageName = picked.name;
    });
  }

  Future<void> _addGalleryImage() async {
    final existing = widget.existing;
    if (existing == null) return;
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _uploadingGallery = true);
    try {
      final bytes = await picked.readAsBytes();
      final uploaded = await _repository.uploadGalleryImage(
        productId: existing.id,
        bytes: bytes,
        filename: picked.name,
        order: _gallery.length,
      );
      if (!mounted) return;
      setState(() {
        _gallery = [..._gallery, uploaded];
        _uploadingGallery = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _uploadingGallery = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _deleteGalleryImage(ProductGalleryImage photo) async {
    final existing = widget.existing;
    if (existing == null) return;
    try {
      await _repository.deleteGalleryImage(existing.id, photo.id);
      if (!mounted) return;
      setState(() {
        _gallery = _gallery.where((item) => item.id != photo.id).toList();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _repository.saveProduct(
        id: widget.existing?.id,
        listingType: _listingType,
        name: _name.text,
        brand: _brand.text,
        size: _size.text,
        price: _price.text,
        description: _description.text,
        usageDuration: _usageDuration.text,
        barterReason: _barterReason.text,
        barterWanted: _barterWanted.text,
        location: _location.text,
        isAvailable: _isAvailable,
        imageBytes: _selectedImageBytes,
        imageFilename: _selectedImageName,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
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
    return Scaffold(
      backgroundColor: MarketplacePalette.background,
      appBar: AppBar(
        backgroundColor: MarketplacePalette.background,
        foregroundColor: MarketplacePalette.heading,
        title: Text(isEditing ? 'Edit Produk' : 'Tambah Produk'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _listingType,
              decoration: const InputDecoration(labelText: 'Jenis Listing'),
              items: const [
                DropdownMenuItem(value: 'THRIFT', child: Text('Thrift')),
                DropdownMenuItem(value: 'BARTER', child: Text('Barter')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _listingType = value);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nama Produk'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nama produk wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Harga (Rp)',
                hintText: 'Contoh: 120000',
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty || int.tryParse(text) == null) {
                  return 'Masukkan harga berupa angka bulat.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _brand,
                    decoration: const InputDecoration(labelText: 'Merek'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _size,
                    decoration: const InputDecoration(labelText: 'Ukuran'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _location,
              decoration: const InputDecoration(
                labelText: 'Lokasi',
                hintText: 'Contoh: Depok, Jakarta Selatan',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _usageDuration,
              decoration: const InputDecoration(
                labelText: 'Durasi Pemakaian',
                hintText: 'Contoh: 6 bulan',
              ),
            ),
            if (_listingType == 'BARTER') ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _barterReason,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Alasan Barter'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _barterWanted,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Barang Barter yang Diterima',
                  helperText: 'Satu barang per baris.',
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: _description,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Deskripsi'),
            ),
            const SizedBox(height: 14),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Produk tersedia'),
              value: _isAvailable,
              activeThumbColor: MarketplacePalette.primary,
              onChanged: (value) => setState(() => _isAvailable = value),
            ),
            const SizedBox(height: 10),
            const Text(
              'Foto Utama',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: MarketplacePalette.heading,
              ),
            ),
            const SizedBox(height: 8),
            if (_selectedImageBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _selectedImageBytes!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              )
            else if (widget.existing != null &&
                widget.existing!.image.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: MarketplaceProductImage(
                    api: widget.api,
                    imagePath: widget.existing!.image,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickPrimaryImage,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(
                _selectedImageName != null
                    ? 'Ganti Foto ($_selectedImageName)'
                    : 'Pilih Foto Utama',
              ),
            ),
            if (isEditing) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Galeri Foto',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: MarketplacePalette.heading,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _uploadingGallery ? null : _addGalleryImage,
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(
                      _uploadingGallery ? 'Mengunggah...' : 'Tambah Foto',
                    ),
                  ),
                ],
              ),
              if (_gallery.isNotEmpty)
                SizedBox(
                  height: 92,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _gallery.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final photo = _gallery[index];
                      return Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 92,
                              height: 92,
                              child: MarketplaceProductImage(
                                api: widget.api,
                                imagePath: photo.image,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => _deleteGalleryImage(photo),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(4),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: MarketplacePalette.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _saving ? null : _submit,
                child: Text(
                  _saving ? 'Menyimpan...' : 'Simpan Produk',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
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
