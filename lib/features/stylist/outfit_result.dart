class OutfitResult {
  const OutfitResult({
    required this.id,
    required this.title,
    required this.version,
    required this.pieces,
    required this.previewSupported,
    this.updatedAt,
    this.prompt,
  });

  final String id;
  final String title;
  final int version;
  final List<OutfitPiece> pieces;
  final bool previewSupported;
  final DateTime? updatedAt;
  final String? prompt;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  factory OutfitResult.fromJson(Object? json) {
    if (json is! Map ||
        json['id'] is! String ||
        !_uuid.hasMatch(json['id'] as String) ||
        json['version'] is! int ||
        (json['version'] as int) < 1) {
      throw const FormatException('Detail outfit tidak valid.');
    }
    final result = json['result'] is Map ? json['result'] as Map : const {};
    final rows = result['pieces'];
    final pieces = rows is List
        ? rows.whereType<Map>().map(OutfitPiece.fromJson).toList()
        : <OutfitPiece>[];
    String? prompt;
    final messages = json['messages'];
    if (messages is List) {
      for (final message in messages.reversed.whereType<Map>()) {
        if (message['role'] == 'user' && message['content'] is String) {
          prompt = message['content'] as String;
          break;
        }
      }
    }
    final title = json['title'];
    return OutfitResult(
      id: json['id'] as String,
      title: title is String && title.trim().isNotEmpty ? title : 'Outfit',
      version: json['version'] as int,
      pieces: pieces,
      previewSupported: result['match'] is Map && pieces.length == 2,
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '')
          ?.toLocal(),
      prompt: prompt,
    );
  }
}

class OutfitPiece {
  const OutfitPiece({required this.name, this.photoId});

  final String name;
  final int? photoId;

  factory OutfitPiece.fromJson(Map json) {
    final image = json['image'];
    int? photoId;
    if (image is Map && image['kind'] == 'url' && image['url'] is String) {
      final uri = Uri.tryParse(image['url'] as String);
      final match = RegExp(r'^/api/v1/wardrobe/photos/([1-9][0-9]*)/$')
          .firstMatch(uri?.path ?? '');
      // Only the ID is used. WardrobePhotoView always calls the configured API.
      photoId = int.tryParse(match?.group(1) ?? '');
    }
    final name = json['name'];
    return OutfitPiece(
      name: name is String && name.isNotEmpty ? name : 'Pakaian',
      photoId: photoId,
    );
  }
}
