// lib/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Import models
import '../models/user.dart';

// Import services
import '../services/biometric_service.dart';
import '../services/database_service.dart';
import '../services/api_service.dart';

class AuthProvider with ChangeNotifier {
  User? _currentUser;
  bool _isAuthenticated = false;
  bool _isLoading = false;

  final BiometricService _biometricService = BiometricService();
  final DatabaseService _databaseService = DatabaseService();
  final ApiService _apiService = ApiService();

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _loadUserFromPreferences();
  }

  Future<void> _loadUserFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');

      if (userId != null) {
        _currentUser = await _databaseService.getUserById(userId);
        if (_currentUser != null) {
          _isAuthenticated = true;
        }
      }
    } catch (e) {
      print('Error loading user from preferences: $e');
    }
    notifyListeners();
  }

  Future<bool> checkBiometricSupport() async {
    return await _biometricService.checkBiometricSupport();
  }

  Future<String> registerWithBiometrics({
    required String username,
    required String email,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Check if biometrics are supported
      final isSupported = await _biometricService.checkBiometricSupport();
      if (!isSupported) {
        _isLoading = false;
        notifyListeners();
        return 'Biometric authentication is not supported on this device';
      }

      // Check if user already exists
      final existingUser = await _databaseService.getUserByUsername(username);
      if (existingUser != null) {
        _isLoading = false;
        notifyListeners();
        return 'Username already exists';
      }

      // Authenticate with biometrics
      final isAuthenticated = await _biometricService.authenticateWithBiometrics(
        localizedReason: 'Register your biometric for attendance marking',
      );

      if (!isAuthenticated) {
        _isLoading = false;
        notifyListeners();
        return 'Biometric authentication failed';
      }

      // Get biometric hash
      final biometricId = await _biometricService.getBiometricHash();

      // Create user
      final user = User(
        username: username,
        email: email,
        biometricId: biometricId,
        createdAt: DateTime.now().toIso8601String(),
      );

      // Save to local database
      final userId = await _databaseService.insertUser(user);
      _currentUser = user.copyWith(id: userId);

      // Try to sync with server (optional)
      try {
        await _apiService.registerUser(_currentUser!);
      } catch (e) {
        print('Could not sync user with server: $e');
      }

      // Save to shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('user_id', userId);

      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return 'Registration successful';

    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Registration failed: $e';
    }
  }

  Future<String> loginWithBiometrics() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Check if biometrics are supported
      final isSupported = await _biometricService.checkBiometricSupport();
      if (!isSupported) {
        _isLoading = false;
        notifyListeners();
        return 'Biometric authentication is not supported on this device';
      }

      // Authenticate with biometrics
      final isAuthenticated = await _biometricService.authenticateWithBiometrics(
        localizedReason: 'Authenticate to access the attendance app',
      );

      if (!isAuthenticated) {
        _isLoading = false;
        notifyListeners();
        return 'Biometric authentication failed';
      }

      // Check if user exists in local database
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');

      if (userId != null) {
        _currentUser = await _databaseService.getUserById(userId);
        if (_currentUser != null) {
          _isAuthenticated = true;
          _isLoading = false;
          notifyListeners();
          return 'Login successful';
        }
      }

      _isLoading = false;
      notifyListeners();
      return 'No registered user found. Please register first.';

    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Login failed: $e';
    }
  }

  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_id');

      _currentUser = null;
      _isAuthenticated = false;
      notifyListeners();
    } catch (e) {
      print('Logout error: $e');
    }
  }

  Future<void> deleteAccount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      await _databaseService.deleteAllData();

      _currentUser = null;
      _isAuthenticated = false;
      notifyListeners();
    } catch (e) {
      print('Delete account error: $e');
    }
  }
}