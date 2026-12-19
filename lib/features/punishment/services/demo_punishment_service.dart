import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/repositories/violation_repository.dart';
import 'package:scrollless/features/punishment/services/focus_challenge_store.dart';
import 'package:scrollless/features/punishment/services/penalty_service.dart';

/// Layanan simulasi KHUSUS Demo Mode (Bab 9.1) untuk presentasi kelas.
///
/// Selalu dijalankan terhadap repository/store demo agar tidak mencampur data
/// produksi pengguna.
class DemoPunishmentService {
  const DemoPunishmentService({
    required this.violationRepository,
    required this.focusStore,
  });

  final ViolationRepository violationRepository;
  final FocusChallengeStore focusStore;

  Future<Violation?> simulateContinuedViolation({
    String packageName = 'com.instagram.android',
    int overLimitMinutes = 5,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final service = PenaltyService(violationRepository);
    return service.recordConfirmedViolation(
      id: 'demo:violation:${timestamp.microsecondsSinceEpoch}',
      packageName: packageName,
      overLimitMinutes: overLimitMinutes,
      occurredAt: timestamp,
    );
  }

  Future<FocusChallengeSession> simulateCompletedFocus({
    int durationSeconds = 30,
    String activityLabel = 'Breathe & reset',
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final session = FocusChallengeSession(
      id: 'demo:focus:${timestamp.microsecondsSinceEpoch}',
      durationSeconds: durationSeconds,
      completedAt: timestamp,
      activityLabel: activityLabel,
      isDemoSimulated: true,
    );
    await focusStore.save(session);
    return session;
  }

  Future<void> resetDemoData() async {
    await violationRepository.clear();
    await focusStore.clear();
  }
}
