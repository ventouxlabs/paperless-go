// A cold start with the biometric lock enabled must show the lock screen on
// the very first frame. Before, _isLocked only flipped on a background
// transition, so a killed-and-relaunched app opened straight to the library.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/app.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/auth/start_lock.dart';
import 'package:paperless_go/core/settings/biometric_grace.dart';
import 'package:paperless_go/features/login/lock_screen.dart';

class _UnauthenticatedAuthState extends AuthState {
  @override
  Future<AuthStatus> build() async => const AuthStatus.unauthenticated();
}

class _EnabledBiometricLock extends BiometricLock {
  @override
  bool build() => true;
}

class _Storage extends SecureStorageService {
  _Storage(this.lockSetting, this.grace);
  String? grace;

  @override
  Future<String?> getBiometricGrace() async => grace;

  @override
  Future<void> saveBiometricGrace(int minutes) async {
    grace = minutes.toString();
  }

  final Future<bool> Function() lockSetting;
  @override
  Future<bool> getBiometricLock() => lockSetting();
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required StartLock startLock,
  String? grace,
  bool useRealLock = false,
  Future<bool> Function()? lockSetting,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith(() => _UnauthenticatedAuthState()),
        if (!useRealLock)
          biometricLockProvider.overrideWith(() => _EnabledBiometricLock()),
        secureStorageProvider.overrideWithValue(
          _Storage(lockSetting ?? () async => true, grace),
        ),
      ],
      child: PaperlessGoApp(startLock: startLock),
    ),
  );
}

Future<void> _returnToApp(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pump();
}

void main() {
  test('grace expires at the exact interval or on clock rollback', () {
    for (final grace in BiometricGrace.values) {
      final limit = Duration(minutes: grace.minutes);
      expect(grace.requiresUnlock(const Duration(seconds: -1)), isTrue);
      if (limit > Duration.zero) {
        expect(
          grace.requiresUnlock(limit - const Duration(seconds: 1)),
          isFalse,
        );
      }
      expect(grace.requiresUnlock(limit), isTrue);
    }
  });

  test(
    'unknown interval defaults to immediate and saved choice reloads',
    () async {
      final storage = _Storage(() async => true, '60');
      final container = ProviderContainer(
        overrides: [secureStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      expect(
        await container.read(biometricGraceProvider.future),
        BiometricGrace.immediately,
      );
      await container
          .read(biometricGraceProvider.notifier)
          .set(BiometricGrace.fiveMinutes);
      expect(storage.grace, '5');
      container.invalidate(biometricGraceProvider);
      expect(
        await container.read(biometricGraceProvider.future),
        BiometricGrace.fiveMinutes,
      );
    },
  );

  testWidgets('a delayed read cannot enable a disabled lock on first pause', (
    tester,
  ) async {
    final setting = Completer<bool>();
    await _pumpApp(
      tester,
      startLock: StartLock.unlocked,
      useRealLock: true,
      lockSetting: () => setting.future,
    );
    await _returnToApp(tester);
    expect(find.byType(LockScreen), findsNothing);
    setting.complete(false);
    await tester.pump();
    await _returnToApp(tester);
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('default requires unlock on the first return', (tester) async {
    await _pumpApp(tester, startLock: StartLock.unlocked);
    await tester.pump();
    await _returnToApp(tester);
    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('brief returns preserve an unlocked session during grace', (
    tester,
  ) async {
    await _pumpApp(tester, startLock: StartLock.unlocked, grace: '1');
    await tester.pump();
    await _returnToApp(tester);
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('grace never unlocks a cold start or pending lock', (
    tester,
  ) async {
    await _pumpApp(tester, startLock: StartLock.locked, grace: '15');
    expect(find.byType(LockScreen), findsOneWidget);
    await tester.pump();
    await _returnToApp(tester);
    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('cold start with biometric lock enabled shows LockScreen on '
      'the first frame', (tester) async {
    await _pumpApp(tester, startLock: StartLock.locked);

    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('cold start without the lock does not show LockScreen', (
    tester,
  ) async {
    await _pumpApp(tester, startLock: StartLock.unlocked);

    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('unknown setting starts locked, then unlocks itself when the '
      'setting re-reads as false', (tester) async {
    await _pumpApp(
      tester,
      startLock: StartLock.unknown,
      lockSetting: () async => false,
    );
    expect(find.byType(LockScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('unknown setting stays locked when it re-reads as true', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      startLock: StartLock.unknown,
      lockSetting: () async => true,
    );
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('unknown setting stays locked when the re-read keeps failing', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      startLock: StartLock.unknown,
      lockSetting: () async => throw StateError('keystore'),
    );
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('routed content is hidden from accessibility while locked', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pumpApp(tester, startLock: StartLock.locked);
    await tester.pump(const Duration(milliseconds: 300));

    // The login screen sits under the lock; none of it may be reachable.
    expect(
      find.bySemanticsLabel('Connect to your Paperless-ngx server'),
      findsNothing,
    );
    expect(find.byType(LockScreen), findsOneWidget);
    handle.dispose();
  });
}
