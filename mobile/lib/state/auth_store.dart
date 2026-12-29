import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/api_client.dart';

class AuthStore extends ChangeNotifier {
  static const String _tokenKey = 'eatsquad_auth_token';
  static const String _onboardingKey = 'eatsquad_onboarding_seen';
  static const String _cityIdKey = 'eatsquad_selected_city_id';

  final ApiClient api;
  SharedPreferences? _prefs;

  bool _initialized = false;
  bool _onboardingSeen = false;
  UserModel? _user;
  String? _selectedCityId;
  bool _googleInitialized = false;
  double? _latitude;
  double? _longitude;
  String? _deliveryLabel;
  bool _isCustomLocation = false;
  bool _locationResolved = false;

  AuthStore({required this.api});

  bool get initialized => _initialized;
  bool get onboardingSeen => _onboardingSeen;
  bool get isAuthenticated => _user != null;
  bool get isPhoneVerified =>
      _user != null &&
      _user!.phoneVerified &&
      (_user!.phone?.trim().isNotEmpty ?? false);
  UserModel? get user => _user;
  String? get selectedCityId => _selectedCityId;
  double? get latitude => _latitude;
  double? get longitude => _longitude;
  String? get deliveryLabel => _deliveryLabel;
  bool get isCustomLocation => _isCustomLocation;
  bool get locationResolved =>
      _locationResolved && _latitude != null && _longitude != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    _onboardingSeen = prefs.getBool(_onboardingKey) ?? false;
    _selectedCityId = prefs.getString(_cityIdKey);

    final savedToken = prefs.getString(_tokenKey);
    await api.init(prefs, savedToken: savedToken);

    if (savedToken != null && savedToken.isNotEmpty) {
      try {
        final data = await api.get('/api/auth/me');
        final parsed = UserModel.fromJson(data['user'] as Map<String, dynamic>);
        if (parsed.role == 'CUSTOMER') {
          _user = parsed;
        } else {
          await _clearSession();
        }
      } catch (_) {
        await _clearSession();
      }
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> updateServerUrl(String url) async {
    if (_prefs == null) return;
    await api.setBaseUrl(_prefs!, url);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _onboardingSeen = true;
    await _prefs?.setBool(_onboardingKey, true);
    notifyListeners();
  }

  Future<void> setSelectedCity(String cityId) async {
    _selectedCityId = cityId;
    await _prefs?.setString(_cityIdKey, cityId);
    notifyListeners();
  }

  void setLocation(
    double lat,
    double lng, {
    String? label,
    bool isCustom = false,
  }) {
    _latitude = lat;
    _longitude = lng;
    if (label != null && label.trim().isNotEmpty) {
      _deliveryLabel = label.trim();
    } else if (!isCustom) {
      _deliveryLabel = 'Current GPS Location';
    }
    _isCustomLocation = isCustom;
    _locationResolved = true;
    notifyListeners();
  }

  void clearLocation() {
    if (!_locationResolved && _latitude == null && _longitude == null) return;
    _latitude = null;
    _longitude = null;
    _deliveryLabel = null;
    _isCustomLocation = false;
    _locationResolved = false;
    notifyListeners();
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final data = await api.post('/api/auth/login', {
      'email': email.trim(),
      'password': password,
    });

    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    if (user.role != 'CUSTOMER') {
      throw const ApiException(
        'Admin and Branch accounts sign in on the Web Portal.',
      );
    }

    final token = data['token'] as String;
    await _saveSession(token, user);
  }

  Future<String> register({
    required String name,
    required String email,
    String? phone,
    required String password,
  }) async {
    final data = await api.post('/api/auth/register', {
      'name': name.trim(),
      'email': email.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      'password': password,
    });
    return (data['email'] as String?) ?? email.trim();
  }

  Future<void> verifyEmail({
    required String email,
    required String code,
  }) async {
    final data = await api.post('/api/auth/verify-email', {
      'email': email.trim(),
      'code': code.trim(),
    });
    final token = data['token'] as String;
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await _saveSession(token, user);
  }

  Future<String> forgotPassword(String email) async {
    final data = await api.post('/api/auth/forgot-password', {
      'email': email.trim(),
    });
    return (data['message'] as String?) ??
        'Password reset code sent to your email.';
  }

  Future<String> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final data = await api.post('/api/auth/reset-password', {
      'email': email.trim(),
      'code': code.trim(),
      'newPassword': newPassword,
    });
    return (data['message'] as String?) ?? 'Password updated successfully.';
  }

  Future<void> signInWithGoogle() async {
    const serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize(
        serverClientId: serverClientId.isNotEmpty ? serverClientId : null,
      );
      _googleInitialized = true;
    }

    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const ApiException(
        'Google Sign-In did not return an ID token. Configure GOOGLE_SERVER_CLIENT_ID when setting up Google Cloud OAuth.',
      );
    }

    final data = await api.post('/api/auth/google', {'idToken': idToken});
    final token = data['token'] as String;
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await _saveSession(token, user);
  }

  Future<void> signInWithGoogleBrowser() async {
    final startUri = Uri.parse('${api.baseUrl}/api/auth/google/start');
    final launched = await launchUrl(
      startUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      throw const ApiException('Could not open browser for Google Sign-In.');
    }
  }

  Future<void> completeTokenLogin(String token) async {
    api.setToken(token);
    try {
      final data = await api.get('/api/auth/me');
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      if (user.role != 'CUSTOMER') {
        await _clearSession();
        throw const ApiException(
          'Admin and Branch accounts sign in on the Web Portal.',
        );
      }
      await _saveSession(token, user);
    } catch (e) {
      await _clearSession();
      rethrow;
    }
  }

  Future<int> sendPhoneOtp(String phone) async {
    final data = await api.post('/api/auth/phone/send-otp', {
      'phone': phone.trim(),
    });
    return (data['cooldownSeconds'] as num?)?.toInt() ?? 60;
  }

  Future<void> verifyPhoneOtp({
    required String phone,
    required String code,
  }) async {
    final data = await api.post('/api/auth/phone/verify-otp', {
      'phone': phone.trim(),
      'code': code.trim(),
    });
    _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    String? phone,
  }) async {
    final data = await api.patch('/api/auth/me', {
      'name': name.trim(),
      'phone': (phone == null || phone.trim().isEmpty) ? null : phone.trim(),
    });
    _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await api.post('/api/auth/logout');
    } catch (_) {
      // Ignore network errors on logout
    }
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _clearSession();
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await api.delete('/api/auth/me');
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.disconnect();
      } catch (_) {}
    }
    await _clearSession();
    notifyListeners();
  }

  Future<void> _saveSession(String token, UserModel user) async {
    api.setToken(token);
    _user = user;
    await _prefs?.setString(_tokenKey, token);
    notifyListeners();
  }

  Future<void> _clearSession() async {
    api.setToken(null);
    _user = null;
    await _prefs?.remove(_tokenKey);
  }
}
