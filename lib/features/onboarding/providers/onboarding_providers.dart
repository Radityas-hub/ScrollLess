import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/onboarding/services/onboarding_store.dart';

// Provider untuk penyimpanan penanda onboarding yang bisa diganti saat menjalankan pengujian.
final onboardingStoreProvider = FutureProvider<OnboardingStore>(
  (ref) => OnboardingStore.open(),
);

// Controller ini menyimpan status apakah pengguna sudah menyelesaikan onboarding beserta aksinya.
class OnboardingCompletionController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final store = await ref.watch(onboardingStoreProvider.future);
    return store.isCompleted();
  }

  // Kita simpan penanda selesai lalu perbarui state supaya StartupGate otomatis mengarahkan pengguna ke halaman utama.
  // Fungsi ini aman kalau dipanggil lebih dari sekali.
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
