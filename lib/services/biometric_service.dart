// lib/services/biometric_service.dart
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';

class BiometricService {
  final LocalAuthentication _localAuth = LocalAuthentication();

  Future<bool> checkBiometricSupport() async {
    try {
      final bool isAvailable = await _localAuth.canCheckBiometrics;
      final bool isDeviceSupported = await _localAuth.isDeviceSupported();
      return isAvailable && isDeviceSupported;
    } on PlatformException catch (e) {
      print('Biometric check error: $e');
      return false;
    }
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      final List<BiometricType> availableBiometrics =
      await _localAuth.getAvailableBiometrics();
      return availableBiometrics;
    } on PlatformException catch (e) {
      print('Available biometrics error: $e');
      return [];
    }
  }

  Future<bool> authenticateWithBiometrics({
    required String localizedReason,
    bool biometricOnly = false,
  }) async {
    try {
      final bool isAuthenticated = await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: AuthenticationOptions(
          biometricOnly: biometricOnly,
          stickyAuth: true,
        ),
      );
      return isAuthenticated;
    } on PlatformException catch (e) {
      print('Authentication error: $e');
      return false;
    }
  }

  Future<String> getBiometricHash() async {
    try {
      final availableBiometrics = await getAvailableBiometrics();
      return availableBiometrics.map((e) => e.toString()).join(',');
    } catch (e) {
      return DateTime.now().millisecondsSinceEpoch.toString();
    }
  }
}