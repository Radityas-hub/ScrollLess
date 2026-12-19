import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/onboarding/services/onboarding_store.dart';

/// Store flag onboarding (bisa di-override di test).
final onboardingStoreProvider = FutureProvider<OnboardingStore>(
  (ref) => OnboardingStore.open(),
);

/// Status "onboarding selesai" + aksi untuk menandainya.
class OnboardingCompletionController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final store = await ref.watch(onboardingStoreProvider.future);
    return store.isCompleted();
  }

  /// Menyimpan flag lalu memperbarui state; StartupGate yang mengalihkan
  /// ke Home. Idempotent bila dipanggil ulang.
  Future<void> complete() async {
    final store = await ref.read(onboardingStoreProvider.future);
    await store.markCompleted();
    state = const AsyncData(true);
  }
}

final onboardingCompletedProvider =
    AsyncNotifierProvider<OnboardingCompletionController, bool>(
      OnboardingCompletionController.new,
    );
