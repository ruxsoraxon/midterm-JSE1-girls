import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/account/account_providers.dart';
import 'package:real_landlords_for_students/account/account_validators.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/auth/fake_auth_service.dart';
import 'package:real_landlords_for_students/data/contact_repository.dart';
import 'package:real_landlords_for_students/auth/auth_validators.dart';
import 'package:real_landlords_for_students/landlord_dashboard/uz_phone.dart';

void main() {
  group('AccountValidators', () {
    test('display name is required and length-limited', () {
      expect(AccountValidators.validateDisplayName(' '), 'Name is required.');
      expect(AccountValidators.validateDisplayName('A'), isNotNull);
      expect(AccountValidators.validateDisplayName('Aziza'), isNull);
      expect(AccountValidators.validateDisplayName('A' * 51), isNotNull);
    });

    test('a student may leave the phone empty, a landlord may not', () {
      expect(AccountValidators.validatePhone('', required: false), isNull);
      expect(
        AccountValidators.validatePhone('', required: true),
        'Phone number is required for landlords.',
      );
    });

    test('a phone that is entered must be an Uzbekistan number', () {
      expect(
        AccountValidators.validatePhone('+90 532 123 45 67', required: false),
        isNotNull,
      );
      expect(
        AccountValidators.validatePhone('90 123 45 67', required: false),
        isNull,
      );
    });
  });

  group('profile data', () {
    late FakeAuthService service;
    late ProviderContainer container;

    setUp(() {
      service = FakeAuthService();
      container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(service)],
      );
      addTearDown(container.dispose);
    });

    test('the profile starts with the name from the email', () async {
      await container
          .read(authSessionProvider.notifier)
          .signUp(email: 'aziza@example.com', password: 'secret123');

      final profile = await container.read(accountProfileProvider.future);

      expect(profile.displayName, 'aziza');
      expect(profile.phone, isNull);
      expect(profile.role, UserRole.student);
    });

    test('updateProfile saves the name and phone', () async {
      final notifier = container.read(authSessionProvider.notifier);
      await notifier.signUp(email: 'aziza@example.com', password: 'secret123');

      await notifier.updateProfile(
        displayName: ' Aziza K ',
        phone: '+998901234567',
      );
      container.invalidate(accountProfileProvider);
      final profile = await container.read(accountProfileProvider.future);

      expect(profile.displayName, 'Aziza K');
      expect(profile.phone, '+998901234567');
    });

    test('a student can clear the phone, a landlord cannot', () async {
      final notifier = container.read(authSessionProvider.notifier);
      await notifier.signUp(email: 'aziza@example.com', password: 'secret123');
      await notifier.updateProfile(
        displayName: 'Aziza',
        phone: '+998901234567',
      );
      await notifier.updateProfile(displayName: 'Aziza');
      expect(service.phoneFor('aziza@example.com'), isNull);

      await notifier.selectRole(
        role: UserRole.landlord,
        phone: '+998901234567',
      );
      await expectLater(
        notifier.updateProfile(displayName: 'Aziza'),
        throwsA(isA<AuthFailure>()),
      );
    });
  });

  test(
    'the contact repository only saves normalized Uzbekistan phones',
    () async {
      final repository = ContactRepository();
      const session = AuthSession(
        userId: 'phone-test-user',
        email: 'a@example.com',
        role: UserRole.student,
        roleSelected: true,
        accessToken: 'token',
      );

      await repository.saveStudentProfilePhone(
        session: session,
        phone: '90 123 45 67',
      );
      expect(
        await repository.getStudentProfilePhone(session: session),
        '+998901234567',
      );

      await expectLater(
        repository.saveStudentProfilePhone(session: session, phone: '12345'),
        throwsA(isA<ContactAccessException>()),
      );
    },
  );

  test('the landlord dashboard phone helper follows the shared rule', () {
    const inputs = [
      '+998 90 123 45 67',
      '998901234567',
      '00998 90 123 45 67',
      '90.123.45.67',
      '8 90 123 45 67',
      '+90 532 123 45 67',
      '12345678',
      'abc',
      '',
    ];
    for (final input in inputs) {
      expect(
        UzbekPhone.normalize(input),
        AuthValidators.normalizePhone(input),
        reason: input,
      );
    }
  });
}
