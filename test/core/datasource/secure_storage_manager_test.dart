import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/datasource/localdata/secure_storage_manager.dart';

void main() {
  final secure = SecureStorageManager();
  Future<String?> stored() => const FlutterSecureStorage().read(
    key: SecureStorageManager.accessTokenKey,
  );

  test('init loads the persisted token into memory', () async {
    FlutterSecureStorage.setMockInitialValues({
      SecureStorageManager.accessTokenKey: 'disk',
    });
    await secure.init();
    expect(secure.accessToken, 'disk');
  });

  test('memory updates synchronously; disk writes keep call order', () async {
    await secure.init();
    final save = secure.saveAccessToken('a');
    expect(secure.accessToken, 'a');
    final clear = secure.clear();
    expect(secure.accessToken, isNull);
    final replace = secure.saveAccessToken('b');
    expect(await Future.wait([save, clear, replace]), [true, true, true]);
    expect(await stored(), 'b');
  });

  test('clear removes the token from disk', () async {
    await secure.saveAccessToken('x');
    await secure.clear();
    await secure.init();
    expect(secure.accessToken, isNull);
    expect(await stored(), isNull);
  });
}
