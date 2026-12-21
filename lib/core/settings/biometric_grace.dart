import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';

enum BiometricGrace {
  immediately(0, 'Immediately'),
  oneMinute(1, '1 minute'),
  fiveMinutes(5, '5 minutes'),
  fifteenMinutes(15, '15 minutes');

  const BiometricGrace(this.minutes, this.label);
  final int minutes;
  final String label;

  // A backwards clock change must not extend the unlocked session.
  bool requiresUnlock(Duration elapsed) =>
      elapsed.isNegative || elapsed >= Duration(minutes: minutes);
}

final biometricGraceProvider =
    AsyncNotifierProvider<BiometricGraceNotifier, BiometricGrace>(
      BiometricGraceNotifier.new,
    );

class BiometricGraceNotifier extends AsyncNotifier<BiometricGrace> {
  @override
  Future<BiometricGrace> build() async {
    try {
      final stored = await ref.watch(secureStorageProvider).getBiometricGrace();
      return BiometricGrace.values.firstWhere(
        (value) => value.minutes.toString() == stored,
        orElse: () => BiometricGrace.immediately,
      );
    } catch (_) {
      return BiometricGrace.immediately;
    }
  }

  Future<void> set(BiometricGrace value) async {
    final previous = state;
    state = const AsyncLoading();
    try {
      await ref.read(secureStorageProvider).saveBiometricGrace(value.minutes);
      state = AsyncData(value);
    } catch (_) {
      state = previous;
      rethrow;
    }
  }
}
