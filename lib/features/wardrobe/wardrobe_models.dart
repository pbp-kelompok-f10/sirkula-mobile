import 'package:json_annotation/json_annotation.dart';

part 'wardrobe_models.g.dart';

@JsonSerializable(createToJson: false)
class WardrobeCategory {
  const WardrobeCategory({required this.id, required this.name});

  final int id;
  final String name;

  factory WardrobeCategory.fromJson(Map<String, dynamic> json) =>
      _$WardrobeCategoryFromJson(json);
}

@JsonSerializable(createToJson: false)
class WardrobePhoto {
  const WardrobePhoto({
    required this.id,
    required this.position,
    required this.url,
  });

  final int id;
  final int position;
  final String url;

  factory WardrobePhoto.fromJson(Map<String, dynamic> json) =>
      _$WardrobePhotoFromJson(json);
}

@JsonSerializable(createToJson: false)
class WardrobeItem {
  const WardrobeItem({
    required this.id,
    required this.name,
    required this.status,
    this.categoryId,
    this.images = const [],
  });

  final int id;
  final String name;
  final String status;

  @JsonKey(name: 'category')
  final int? categoryId;

  final List<WardrobePhoto> images;

  bool get isDraft => status == 'draft';

  bool get isActive => status == 'active';

  String get displayName =>
      name.trim().isEmpty ? 'Pakaian tanpa nama' : name.trim();

  WardrobePhoto? get coverPhoto {
    if (images.isEmpty) return null;
    return images.reduce(
      (first, next) => next.position < first.position ? next : first,
    );
  }

  factory WardrobeItem.fromJson(Map<String, dynamic> json) =>
      _$WardrobeItemFromJson(json);
}
