import 'package:hive_ce/hive.dart';

const onboardingBoxName = 'onboarding';
const onboardingCompletedKey = 'completed';

/// Penanda onboarding sudah diselesaikan (Box `onboarding`).
///
/// Dipakai StartupGate agar onboarding tidak muncul lagi setiap launch,
/// termasuk setelah pengguna mencabut izin notifikasi di kemudian hari.
class OnboardingStore {
  OnboardingStore(this._box);

  final Box<dynamic> _box;

  static Future<OnboardingStore> open() async {
    final box = await Hive.openBox<dynamic>(onboardingBoxName);
    return OnboardingStore(box);
  }

  bool isCompleted() => _box.get(onboardingCompletedKey) == true;

  Future<void> markCompleted() => _box.put(onboardingCompletedKey, true);

  /// Untuk testing/dev reset. Jangan dipakai di jalur produksi.
  Future<void> reset() => _box.delete(onboardingCompletedKey);
}
