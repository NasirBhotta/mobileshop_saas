import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobileshop_saas/features/auth/data/repositories/auth_repository.dart';
import 'package:mobileshop_saas/features/auth/domain/auth_redirect.dart';
import 'package:mobileshop_saas/features/auth/presentation/providers/auth_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('desktop OAuth returns to the registered app protocol', () {
    expect(
      googleOAuthRedirectUrl(),
      'io.supabase.mobileshop://login-callback/',
    );
  });

  test('web OAuth returns to the current app without stale parameters', () {
    expect(
      googleOAuthRedirectUrl(
        browserUri: Uri.parse('http://localhost:8080/?old=1#/login'),
      ),
      'http://localhost:8080/',
    );
  });

  group('Google OAuth launch', () {
    late _AuthRepository repository;
    late ProviderContainer container;

    setUp(() {
      repository = _AuthRepository();
      container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
      );
    });

    tearDown(() async {
      container.dispose();
      await repository.events.close();
    });

    test(
      'browser launch allows a retry if the user closes the browser',
      () async {
        final controller = container.read(authControllerProvider.notifier);
        expect(await controller.loginWithGoogle(), isTrue);
        expect(container.read(authControllerProvider).isLoading, isFalse);
        expect(await controller.loginWithGoogle(), isTrue);
        expect(repository.launches, 2);
      },
    );

    test('failed browser launch is reported as an error', () async {
      repository.launchSucceeds = false;
      final controller = container.read(authControllerProvider.notifier);
      expect(await controller.loginWithGoogle(), isFalse);
      expect(container.read(authControllerProvider).hasError, isTrue);
    });

    test('callback errors are displayed and a retry can start', () async {
      final controller = container.read(authControllerProvider.notifier);
      expect(await controller.loginWithGoogle(), isTrue);

      const error = AuthException('access_denied');
      repository.events.addError(error, StackTrace.current);
      await Future<void>.delayed(Duration.zero);
      await container.pump();

      expect(container.read(authControllerProvider).error, error);
      expect(await controller.loginWithGoogle(), isTrue);
      expect(container.read(authControllerProvider).hasError, isFalse);
    });
  });
}

class _AuthRepository extends Fake implements AuthRepository {
  final events = StreamController<AuthState>.broadcast();
  bool launchSucceeds = true;
  int launches = 0;

  @override
  Stream<AuthState> get authStateChanges => events.stream;

  @override
  Future<bool> signInWithGoogle() async {
    launches++;
    return launchSucceeds;
  }
}
