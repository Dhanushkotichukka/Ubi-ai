import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../../core/errors/failure.dart';

abstract class VaultRemoteDataSource {
  Future<void> saveSecret(String key, String value);
  Future<String?> getSecret(String key);
  Future<void> deleteSecret(String key);
  Future<Map<String, String>> getAllSecrets();
}

class VaultRemoteDataSourceImpl implements VaultRemoteDataSource {
  final FlutterSecureStorage storage;

  VaultRemoteDataSourceImpl(this.storage);

  @override
  Future<void> saveSecret(String key, String value) async {
    try {
      await storage.write(key: key, value: value);
    } catch (e) {
      throw VaultFailure(e.toString());
    }
  }

  @override
  Future<String?> getSecret(String key) async {
    try {
      return await storage.read(key: key);
    } catch (e) {
      throw VaultFailure(e.toString());
    }
  }

  @override
  Future<void> deleteSecret(String key) async {
    try {
      await storage.delete(key: key);
    } catch (e) {
      throw VaultFailure(e.toString());
    }
  }

  @override
  Future<Map<String, String>> getAllSecrets() async {
    try {
      return await storage.readAll();
    } catch (e) {
      throw VaultFailure(e.toString());
    }
  }
}
