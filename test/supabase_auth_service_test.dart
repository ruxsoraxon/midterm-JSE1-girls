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

void main() {
  test('signIn posts email and password, then reads the role', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/auth/v1/token') {
        expect(request.url.queryParameters['grant_type'], 'password');
        expect(request.headers['apikey'], _config.publishableKey);
        expect(jsonDecode(request.body), {
          'email': 'ali@example.com',
          'password': 'secret123',
        });
        return _json({
          'access_token': 'token-1',
          'user': {'id': 'user-1', 'email': 'ali@example.com'},
        });
      }
      expect(request.url.path, '/rest/v1/profiles');
      expect(request.url.queryParameters['id'], 'eq.user-1');
      expect(request.headers['Authorization'], 'Bearer token-1');
      return _json([
        {'role': 'landlord'},
      ]);
    });

    final session = await _service(client)
        .signIn(email: ' ali@example.com ', password: 'secret123');

    expect(session.userId, 'user-1');
    expect(session.email, 'ali@example.com');
    expect(session.role, UserRole.landlord);
    expect(session.accessToken, 'token-1');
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
        'user': {'id': 'user-2', 'email': 'new@example.com'},
      });
    });

    final session = await _service(client)
        .signUp(email: 'new@example.com', password: 'secret123');

    expect(session, isNotNull);
    expect(session!.userId, 'user-2');
    expect(session.role, UserRole.student);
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

  test('selectRole sends only the role and the phone', () async {
    late Map<String, dynamic> sentBody;
    final client = MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/rest/v1/profiles');
      expect(request.url.queryParameters['id'], 'eq.user-1');
      expect(request.headers['Authorization'], 'Bearer token-1');
      sentBody = jsonDecode(request.body) as Map<String, dynamic>;
      return _json([
        {'role': 'landlord'},
      ]);
    });
    const session = AuthSession(
      userId: 'user-1',
      email: 'ali@example.com',
      role: UserRole.student,
      accessToken: 'token-1',
    );

    final updated = await _service(client).selectRole(
      session: session,
      role: UserRole.landlord,
      phone: ' +998 90 123 45 67 ',
    );

    expect(sentBody, {'role': 'landlord', 'phone': '+998 90 123 45 67'});
    expect(updated.role, UserRole.landlord);
  });

  test('selectRole for a student sends no phone', () async {
    late Map<String, dynamic> sentBody;
    final client = MockClient((request) async {
      sentBody = jsonDecode(request.body) as Map<String, dynamic>;
      return _json([
        {'role': 'student'},
      ]);
    });
    const session = AuthSession(
      userId: 'user-1',
      email: 'a@example.com',
      role: UserRole.student,
      accessToken: 'token-1',
    );

    await _service(client).selectRole(session: session, role: UserRole.student);

    expect(sentBody, {'role': 'student'});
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
}
