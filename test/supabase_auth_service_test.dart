import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/supabase_auth_service.dart';
import 'package:real_landlords_for_students/data/supabase_listing_repository.dart';

const _config = SupabaseConfig(
  url: 'https://project.example',
  publishableKey: 'sb_publishable_test',
);

const _session = AuthSession(
  userId: 'user-1',
  email: 'ali@example.com',
  role: UserRole.student,
  roleSelected: false,
  accessToken: 'token-1',
);

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Matcher _failure(AuthFailureReason reason) => throwsA(
  isA<AuthFailure>().having((failure) => failure.reason, 'reason', reason),
);

SupabaseAuthService _service(MockClient client) =>
    SupabaseAuthService(config: _config, client: client);

/// Answers the token request, then the profile request.
MockClient _tokenClient({
  required Map<String, dynamic> profile,
  void Function(http.Request request)? onTokenRequest,
}) {
  return MockClient((request) async {
    if (request.url.path == '/auth/v1/token') {
      onTokenRequest?.call(request);
      return _json({
        'access_token': 'token-1',
        'refresh_token': 'refresh-1',
        'user': {'id': 'user-1', 'email': 'ali@example.com'},
      });
    }
    expect(request.url.path, '/rest/v1/profiles');
    expect(request.url.queryParameters['id'], 'eq.user-1');
    expect(request.url.queryParameters['select'], 'role,role_selected');
    expect(request.headers['Authorization'], 'Bearer token-1');
    return _json([profile]);
  });
}

void main() {
  test('signIn posts email and password, then reads the profile', () async {
    final client = _tokenClient(
      profile: {'role': 'landlord', 'role_selected': true},
      onTokenRequest: (request) {
        expect(request.url.queryParameters['grant_type'], 'password');
        expect(request.headers['apikey'], _config.publishableKey);
        expect(jsonDecode(request.body), {
          'email': 'ali@example.com',
          'password': 'secret123',
        });
      },
    );

    final session = await _service(client)
        .signIn(email: ' ali@example.com ', password: 'secret123');

    expect(session.userId, 'user-1');
    expect(session.email, 'ali@example.com');
    expect(session.role, UserRole.landlord);
    expect(session.roleSelected, isTrue);
    expect(session.accessToken, 'token-1');
    expect(session.refreshToken, 'refresh-1');
  });

  test('signIn reports a role step that was never finished', () async {
    final client = _tokenClient(
      profile: {'role': 'student', 'role_selected': false},
    );

    final session = await _service(client)
        .signIn(email: 'ali@example.com', password: 'secret123');

    expect(session.roleSelected, isFalse);
  });

  test('signIn maps invalid credentials', () async {
    final client = MockClient(
      (request) async => _json({
        'code': 400,
        'error_code': 'invalid_credentials',
        'msg': 'Invalid login credentials',
      }, 400),
    );

    await expectLater(
      _service(client).signIn(email: 'a@example.com', password: 'wrong'),
      _failure(AuthFailureReason.invalidCredentials),
    );
  });

  test('signIn maps an unconfirmed email', () async {
    final client = MockClient(
      (request) async =>
          _json({'error_code': 'email_not_confirmed', 'msg': 'Confirm'}, 400),
    );

    await expectLater(
      _service(client).signIn(email: 'a@example.com', password: 'secret123'),
      _failure(AuthFailureReason.emailNotConfirmed),
    );
  });

  test('signUp sends only email and password', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/auth/v1/signup');
      expect(jsonDecode(request.body), {
        'email': 'new@example.com',
        'password': 'secret123',
      });
      return _json({
        'access_token': 'token-2',
        'refresh_token': 'refresh-2',
        'user': {'id': 'user-2', 'email': 'new@example.com'},
      });
    });

    final session = await _service(client)
        .signUp(email: 'new@example.com', password: 'secret123');

    expect(session, isNotNull);
    expect(session!.userId, 'user-2');
    expect(session.role, UserRole.student);
    expect(session.roleSelected, isFalse);
    expect(session.refreshToken, 'refresh-2');
  });

  test('signUp returns null when the email must be confirmed', () async {
    final client = MockClient(
      (request) async => _json({'id': 'user-3', 'email': 'new@example.com'}),
    );

    final session = await _service(client)
        .signUp(email: 'new@example.com', password: 'secret123');

    expect(session, isNull);
  });

  test('signUp maps a taken email and a weak password', () async {
    final taken = MockClient(
      (request) async =>
          _json({'error_code': 'user_already_exists', 'msg': 'Taken'}, 422),
    );
    final weak = MockClient(
      (request) async =>
          _json({'error_code': 'weak_password', 'msg': 'Weak'}, 422),
    );

    await expectLater(
      _service(taken).signUp(email: 'a@example.com', password: 'secret123'),
      _failure(AuthFailureReason.emailAlreadyRegistered),
    );
    await expectLater(
      _service(weak).signUp(email: 'a@example.com', password: 'secret123'),
      _failure(AuthFailureReason.weakPassword),
    );
  });

  test('restoreSession trades the refresh token for a new session', () async {
    final client = _tokenClient(
      profile: {'role': 'student', 'role_selected': true},
      onTokenRequest: (request) {
        expect(request.url.queryParameters['grant_type'], 'refresh_token');
        expect(jsonDecode(request.body), {'refresh_token': 'refresh-old'});
      },
    );

    final session = await _service(client).restoreSession('refresh-old');

    expect(session, isNotNull);
    expect(session!.userId, 'user-1');
    expect(session.roleSelected, isTrue);
    expect(session.refreshToken, 'refresh-1');
  });

  test(
    'restoreSession returns null for a token that is no longer valid',
    () async {
      final client = MockClient(
        (request) async => _json({
          'error_code': 'refresh_token_not_found',
          'msg': 'Gone',
        }, 400),
      );

      expect(await _service(client).restoreSession('stale'), isNull);
    },
  );

  test('restoreSession reports an unreachable server', () async {
    final client = MockClient((request) async => http.Response('', 503));

    await expectLater(
      _service(client).restoreSession('refresh-old'),
      _failure(AuthFailureReason.network),
    );
  });

  test('selectRole sends the role, the done flag and the phone', () async {
    late Map<String, dynamic> sentBody;
    final client = MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/rest/v1/profiles');
      expect(request.url.queryParameters['id'], 'eq.user-1');
      expect(request.url.queryParameters['select'], 'role,role_selected');
      expect(request.headers['Authorization'], 'Bearer token-1');
      sentBody = jsonDecode(request.body) as Map<String, dynamic>;
      return _json([
        {'role': 'landlord', 'role_selected': true},
      ]);
    });

    final updated = await _service(client).selectRole(
      session: _session,
      role: UserRole.landlord,
      phone: ' +998901234567 ',
    );

    expect(sentBody, {
      'role': 'landlord',
      'role_selected': true,
      'phone': '+998901234567',
    });
    expect(updated.role, UserRole.landlord);
    expect(updated.roleSelected, isTrue);
  });

  test('selectRole for a student sends no phone', () async {
    late Map<String, dynamic> sentBody;
    final client = MockClient((request) async {
      sentBody = jsonDecode(request.body) as Map<String, dynamic>;
      return _json([
        {'role': 'student', 'role_selected': true},
      ]);
    });

    await _service(client)
        .selectRole(session: _session, role: UserRole.student);

    expect(sentBody, {'role': 'student', 'role_selected': true});
  });

  test('server errors and offline map to a network failure', () async {
    final serverError = MockClient((request) async => http.Response('', 503));
    final offline = MockClient(
      (request) async => throw http.ClientException('offline'),
    );

    await expectLater(
      _service(serverError)
          .signIn(email: 'a@example.com', password: 'secret123'),
      _failure(AuthFailureReason.network),
    );
    await expectLater(
      _service(offline).signIn(email: 'a@example.com', password: 'secret123'),
      _failure(AuthFailureReason.network),
    );
  });

  test('requestPasswordReset posts only the email', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/auth/v1/recover');
      expect(jsonDecode(request.body), {'email': 'ali@example.com'});
      return _json({});
    });

    await _service(client).requestPasswordReset(' ali@example.com ');
  });

  test('resendConfirmation asks for a new signup email', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/auth/v1/resend');
      expect(jsonDecode(request.body), {
        'type': 'signup',
        'email': 'ali@example.com',
      });
      return _json({});
    });

    await _service(client).resendConfirmation('ali@example.com');
  });

  test('a rate-limited email request maps to rateLimited', () async {
    final client = MockClient(
      (request) async => _json({
        'code': 429,
        'error_code': 'over_email_send_rate_limit',
        'msg': 'Too many emails',
      }, 429),
    );

    await expectLater(
      _service(client).requestPasswordReset('ali@example.com'),
      _failure(AuthFailureReason.rateLimited),
    );
    await expectLater(
      _service(client).resendConfirmation('ali@example.com'),
      _failure(AuthFailureReason.rateLimited),
    );
  });

  test('loadProfile reads the name, phone and role', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/rest/v1/profiles');
      expect(request.url.queryParameters['select'], 'display_name,phone,role');
      expect(request.url.queryParameters['id'], 'eq.user-1');
      expect(request.headers['Authorization'], 'Bearer token-1');
      return _json([
        {
          'display_name': 'Ali Valiev',
          'phone': '+998901234567',
          'role': 'landlord',
        },
      ]);
    });

    final profile = await _service(client).loadProfile(session: _session);

    expect(profile.displayName, 'Ali Valiev');
    expect(profile.phone, '+998901234567');
    expect(profile.role, UserRole.landlord);
  });

  test(
    'updateProfile sends the name and phone, and null clears the phone',
    () async {
      final bodies = <Map<String, dynamic>>[];
      final client = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.queryParameters['id'], 'eq.user-1');
        expect(
          request.url.queryParameters['select'],
          'display_name,phone,role',
        );
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return _json([
          {'display_name': 'Ali Valiev', 'phone': null, 'role': 'student'},
        ]);
      });

      await _service(client).updateProfile(
        session: _session,
        displayName: ' Ali Valiev ',
        phone: '+998901234567',
      );
      await _service(client)
          .updateProfile(session: _session, displayName: 'Ali Valiev');

      expect(bodies[0], {
        'display_name': 'Ali Valiev',
        'phone': '+998901234567',
      });
      expect(bodies[1], {'display_name': 'Ali Valiev', 'phone': null});
    },
  );
}
