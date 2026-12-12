import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/supabase_listing_repository.dart' show SupabaseConfig;
import 'auth_models.dart';
import 'auth_service.dart';

/// Talks to Supabase Auth (GoTrue) and the profiles table over REST.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService({required this._config, http.Client? client})
    : _client = client ?? http.Client();

  final SupabaseConfig _config;
  final http.Client _client;

  String get _baseUrl => _config.url.endsWith('/')
      ? _config.url.substring(0, _config.url.length - 1)
      : _config.url;

  Map<String, String> _headers([String? accessToken]) => {
    'apikey': _config.publishableKey,
    if (accessToken != null) 'Authorization': 'Bearer $accessToken',
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  @override
  Future<AuthSession?> signUp({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _client.post(
        Uri.parse('$_baseUrl/auth/v1/signup'),
        headers: _headers(),
        body: jsonEncode({'email': email.trim(), 'password': password}),
      ),
    );
    final body = _decodeOrThrow(response);
    final token = body['access_token'];
    if (token is! String) {
      // Email confirmation is on: the account exists but has no session yet.
      return null;
    }
    final user = _userFrom(body);
    return AuthSession(
      userId: user['id'] as String,
      email: (user['email'] as String?) ?? email.trim(),
      role: UserRole.student,
      roleSelected: false,
      accessToken: token,
      refreshToken: body['refresh_token'] as String?,
    );
  }

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _client.post(
        Uri.parse('$_baseUrl/auth/v1/token?grant_type=password'),
        headers: _headers(),
        body: jsonEncode({'email': email.trim(), 'password': password}),
      ),
    );
    return _sessionFromTokenResponse(
      _decodeOrThrow(response),
      fallbackEmail: email.trim(),
    );
  }

  @override
  Future<AuthSession?> restoreSession(String refreshToken) async {
    final response = await _send(
      () => _client.post(
        Uri.parse('$_baseUrl/auth/v1/token?grant_type=refresh_token'),
        headers: _headers(),
        body: jsonEncode({'refresh_token': refreshToken}),
      ),
    );
    if (response.statusCode >= 400 && response.statusCode < 500) {
      // The saved token was revoked, used up, or expired.
      return null;
    }
    return _sessionFromTokenResponse(
      _decodeOrThrow(response),
      fallbackEmail: '',
    );
  }

  @override
  Future<AuthSession> selectRole({
    required AuthSession session,
    required UserRole role,
    String? phone,
  }) async {
    final trimmedPhone = phone?.trim();
    final response = await _send(
      () => _client.patch(
        Uri.parse(
          '$_baseUrl/rest/v1/profiles'
          '?id=eq.${Uri.encodeComponent(session.userId)}'
          '&select=role,role_selected',
        ),
        headers: {
          ..._headers(session.accessToken),
          'Prefer': 'return=representation',
        },
        body: jsonEncode({
          'role': role.name,
          'role_selected': true,
          if (trimmedPhone != null && trimmedPhone.isNotEmpty)
            'phone': trimmedPhone,
        }),
      ),
    );
    if (!_isOk(response)) {
      throw _failureFor(response);
    }
    final rows = _decodeList(response);
    if (rows.isEmpty) {
      // Row-level security hid the row, or the profile does not exist.
      throw const AuthFailure(AuthFailureReason.unknown);
    }
    final row = rows.first;
    return session.copyWith(
      role: UserRole.fromName(row['role'] as String?),
      roleSelected: row['role_selected'] == true,
    );
  }

  @override
  Future<void> signOut({required AuthSession session}) async {
    try {
      await _client.post(
        Uri.parse('$_baseUrl/auth/v1/logout'),
        headers: _headers(session.accessToken),
      );
    } catch (_) {
      // Signing out locally always succeeds, even if the server is unreachable.
    }
  }

  Future<AuthSession> _sessionFromTokenResponse(
    Map<String, dynamic> body, {
    required String fallbackEmail,
  }) async {
    final token = body['access_token'];
    final user = _userFrom(body);
    if (token is! String || user['id'] is! String) {
      throw const AuthFailure(AuthFailureReason.unknown);
    }
    final userId = user['id'] as String;
    final profile = await _loadProfile(userId, token);
    return AuthSession(
      userId: userId,
      email: (user['email'] as String?) ?? fallbackEmail,
      role: UserRole.fromName(profile['role'] as String?),
      roleSelected: profile['role_selected'] == true,
      accessToken: token,
      refreshToken: body['refresh_token'] as String?,
    );
  }

  Future<Map<String, dynamic>> _loadProfile(
    String userId,
    String accessToken,
  ) async {
    final response = await _send(
      () => _client.get(
        Uri.parse(
          '$_baseUrl/rest/v1/profiles'
          '?select=role,role_selected&id=eq.${Uri.encodeComponent(userId)}',
        ),
        headers: _headers(accessToken),
      ),
    );
    if (!_isOk(response)) {
      throw _failureFor(response);
    }
    final rows = _decodeList(response);
    if (rows.isEmpty) {
      throw const AuthFailure(AuthFailureReason.unknown);
    }
    return rows.first;
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request();
    } on http.ClientException {
      throw const AuthFailure(AuthFailureReason.network);
    }
  }

  bool _isOk(http.Response response) =>
      response.statusCode >= 200 && response.statusCode < 300;

  Map<String, dynamic> _decodeOrThrow(http.Response response) {
    if (!_isOk(response)) {
      throw _failureFor(response);
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const AuthFailure(AuthFailureReason.unknown);
    }
    return decoded;
  }

  List<Map<String, dynamic>> _decodeList(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const AuthFailure(AuthFailureReason.unknown);
    }
    return decoded.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Map<String, dynamic> _userFrom(Map<String, dynamic> body) {
    final user = body['user'];
    return user is Map<String, dynamic> ? user : body;
  }

  AuthFailure _failureFor(http.Response response) {
    if (response.statusCode >= 500) {
      return const AuthFailure(AuthFailureReason.network);
    }
    String? code;
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic> && body['error_code'] is String) {
        code = body['error_code'] as String;
      }
    } on FormatException {
      code = null;
    }
    return switch (code) {
      'invalid_credentials' => const AuthFailure(
        AuthFailureReason.invalidCredentials,
      ),
      'email_not_confirmed' => const AuthFailure(
        AuthFailureReason.emailNotConfirmed,
      ),
      'user_already_exists' || 'email_exists' => const AuthFailure(
        AuthFailureReason.emailAlreadyRegistered,
      ),
      'weak_password' => const AuthFailure(AuthFailureReason.weakPassword),
      _ => const AuthFailure(AuthFailureReason.unknown),
    };
  }
}
