import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart';
import '../utils/validators.dart';
import '../utils/logger.dart';

class AuthController extends ChangeNotifier {
  final SupabaseClient supabase = Supabase.instance.client;

  bool _loading = false;
  bool get loading => _loading;

  AppUser? _profile;
  AppUser? get profile => _profile;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  User? get currentUser => supabase.auth.currentUser;
  bool get isLoggedIn => currentUser != null;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    if (!Validators.isValidEmail(email)) {
      _setError('Please enter a valid email address');
      return false;
    }

    if (!Validators.isValidPassword(password)) {
      _setError('Password must be at least 8 characters long');
      return false;
    }

    _setLoading(true);
    _clearError();

    try {
      final response = await supabase.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      if (response.user == null) {
        throw Exception('Authentication failed');
      }

      final uid = response.user!.id;
      await _ensureProfile(uid, email: response.user!.email);
      await _loadProfile(uid);

      AppLogger.info('User signed in successfully: $uid');
      return true;
    } on AuthException catch (e) {
      String message = _getAuthErrorMessage(e);
      _setError(message);
      AppLogger.error('Sign in failed: ${e.message}');
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      AppLogger.error('Sign in error: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!Validators.isValidName(name)) {
      _setError('Please enter a valid name');
      return false;
    }

    if (!Validators.isValidEmail(email)) {
      _setError('Please enter a valid email address');
      return false;
    }

    if (!Validators.isValidPassword(password)) {
      _setError(
        'Password must be at least 8 characters with uppercase, lowercase, and number',
      );
      return false;
    }

    _setLoading(true);
    _clearError();

    try {
      final response = await supabase.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final uid = response.user?.id;
      if (uid == null) {
        throw Exception('Registration failed - no user ID');
      }

      // Create profile with sanitized data
      await _ensureProfile(
        uid,
        email: email.trim().toLowerCase(),
        name: Validators.sanitizeName(name),
      );

      await _loadProfile(uid);
      AppLogger.info('User registered successfully: $uid');
      return true;
    } on AuthException catch (e) {
      String message = _getAuthErrorMessage(e);
      _setError(message);
      AppLogger.error('Registration failed: ${e.message}');
      return false;
    } catch (e) {
      _setError('Registration failed. Please try again.');
      AppLogger.error('Registration error: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    _clearError();

    try {
      await supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'com.example.testing://login-callback',
      );

      // Wait for auth state to update
      await Future.delayed(const Duration(milliseconds: 500));

      final uid = supabase.auth.currentUser?.id;
      final email = supabase.auth.currentUser?.email;

      if (uid == null || email == null) {
        throw Exception('Google sign-in failed - missing user data');
      }

      await _ensureProfile(
        uid,
        email: email,
        name: supabase.auth.currentUser?.userMetadata?['full_name'] ?? '',
      );
      await _loadProfile(uid);

      AppLogger.info('Google sign-in successful: $uid');
      return true;
    } on AuthException catch (e) {
      _setError('Google sign-in failed: ${e.message}');
      AppLogger.error('Google sign-in failed: ${e.message}');
      return false;
    } catch (e) {
      _setError('Google sign-in failed. Please try again.');
      AppLogger.error('Google sign-in error: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    try {
      await supabase.auth.signOut();
      _profile = null;
      _clearError();
      AppLogger.info('User signed out');
      notifyListeners();
    } catch (e) {
      AppLogger.error('Sign out error: $e');
    }
  }

  Future<bool> resetPassword(String email) async {
    if (!Validators.isValidEmail(email)) {
      _setError('Please enter a valid email address');
      return false;
    }

    _setLoading(true);
    _clearError();

    try {
      await supabase.auth.resetPasswordForEmail(email.trim().toLowerCase());
      AppLogger.info('Password reset sent to: $email');
      return true;
    } on AuthException catch (e) {
      _setError('Failed to send reset email: ${e.message}');
      AppLogger.error('Password reset failed: ${e.message}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshProfile() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid != null) await _loadProfile(uid);
  }

  Future<bool> updateName(String name) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      _setError('Not authenticated');
      return false;
    }

    if (!Validators.isValidName(name)) {
      _setError('Please enter a valid name');
      return false;
    }

    _setLoading(true);
    _clearError();

    try {
      final sanitizedName = Validators.sanitizeName(name);
      final response = await supabase
          .from('profiles')
          .update({'name': sanitizedName})
          .eq('user_id', uid)
          .select()
          .single();

      _profile = AppUser.fromJson(response);
      AppLogger.info('Profile updated for user: $uid');
      notifyListeners();
      return true;
    } on PostgrestException catch (e) {
      _setError('Failed to update profile: ${e.message}');
      AppLogger.error('Profile update failed: ${e.message}');
      return false;
    } catch (e) {
      _setError('Failed to update profile. Please try again.');
      AppLogger.error('Profile update error: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _loadProfile(String uid) async {
    try {
      final row = await supabase
          .from('profiles')
          .select()
          .eq('user_id', uid)
          .maybeSingle();

      if (row == null) {
        await _ensureProfile(uid, email: supabase.auth.currentUser?.email);
        final created = await supabase
            .from('profiles')
            .select()
            .eq('user_id', uid)
            .single();
        _profile = AppUser.fromJson(created);
      } else {
        _profile = AppUser.fromJson(row);
      }
      notifyListeners();
    } catch (e) {
      AppLogger.error('Failed to load profile: $e');
      // Don't throw - let the UI handle missing profile gracefully
    }
  }

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  String _getAuthErrorMessage(AuthException e) {
    switch (e.message) {
      case 'Invalid login credentials':
        return 'Invalid email or password. Please try again.';
      case 'Email not confirmed':
        return 'Please check your email and click the confirmation link.';
      case 'User already registered':
        return 'An account with this email already exists.';
      default:
        return e.message;
    }
  }

  Future<void> _ensureProfile(String uid, {String? email, String? name}) async {
    try {
      final existing = await supabase
          .from('profiles')
          .select('user_id')
          .eq('user_id', uid)
          .maybeSingle();

      if (existing == null) {
        await supabase.from('profiles').insert({
          'user_id': uid,
          'email': email ?? '',
          'name': Validators.sanitizeName(name ?? ''),
        });
        AppLogger.info('Profile created for user: $uid');
      }
    } on PostgrestException catch (e) {
      AppLogger.error('Failed to ensure profile: ${e.message}');
      throw Exception('Failed to create user profile');
    }
  }
}
