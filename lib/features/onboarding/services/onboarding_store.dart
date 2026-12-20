import 'package:hive_ce/hive.dart';

const onboardingBoxName = 'onboarding';
const onboardingCompletedKey = 'completed';

// Penyimpanan lokal di dalam box onboarding untuk menandai bahwa pengguna sudah menyelesaikan pengenalan awal.
// StartupGate membaca nilai ini supaya layar onboarding tidak muncul berulang kali setiap aplikasi dibuka,
// termasuk apabila di kemudian hari pengguna sempat mencabut izin notifikasi.
class OnboardingStore {
  OnboardingStore(this._box);

  final Box<dynamic> _box;

  static Future<OnboardingStore> open() async {
    final box = await Hive.openBox<dynamic>(onboardingBoxName);
    return OnboardingStore(box);
  }

  bool isCompleted() => _box.get(onboardingCompletedKey) == true;

  Future<void> markCompleted() => _box.put(onboardingCompletedKey, true);

  // Hanya dipakai untuk mereset status saat pengujian atau pengembangan, jangan dipanggil pada alur utama.
  Future<void> reset() => _box.delete(onboardingCompletedKey);
}
