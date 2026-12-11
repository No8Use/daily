import 'package:daily/utils/image_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ImageStorageService instance can be created', () {
    final service = ImageStorageService();
    expect(service, isNotNull);
  });
}
