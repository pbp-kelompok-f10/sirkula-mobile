import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/features/wardrobe/wardrobe_models.dart';

void main() {
  test('parses a draft with no category and a private photo', () {
    final item = WardrobeItem.fromJson({
      'id': 5,
      'name': '',
      'status': 'draft',
      'category': null,
      'images': [
        {
          'id': 11,
          'position': 1,
          'url': 'https://example.com/api/v1/wardrobe/photos/11/',
        },
      ],
    });

    expect(item.isDraft, isTrue);
    expect(item.categoryId, isNull);
    expect(item.images.single.id, 11);
    expect(item.images.single.position, 1);
    expect(item.images.single.url, endsWith('/wardrobe/photos/11/'));
  });
}
