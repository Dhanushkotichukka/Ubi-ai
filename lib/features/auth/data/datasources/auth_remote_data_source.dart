import 'package:local_auth/local_auth.dart';
import '../../../../core/errors/failure.dart';

abstract class AuthRemoteDataSource {
  Future<bool> authenticate();
  Future<bool> isBiometricAvailable();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final LocalAuthentication auth;

  AuthRemoteDataSourceImpl(this.auth);

  @override
  Future<bool> authenticate() async {
    try {
      return await auth.authenticate(
        localizedReason: 'Please authenticate to access Ubi Vault',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (e) {
      throw AuthFailure(e.toString());
    }
  }

  @override
  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await auth.canCheckBiometrics;
      final isDeviceSupported = await auth.isDeviceSupported();
      return canCheck && isDeviceSupported;
    } catch (e) {
       throw AuthFailure(e.toString());
    }
  }
}
