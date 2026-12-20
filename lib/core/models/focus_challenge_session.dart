import 'package:hive_ce/hive.dart';

part 'focus_challenge_session.g.dart';

// Model ini menyimpan catatan setiap sesi Focus Challenge yang berhasil diselesaikan oleh pengguna.
@HiveType(typeId: 4)
class FocusChallengeSession {
  const FocusChallengeSession({
    required this.id,
    required this.durationSeconds,
    required this.completedAt,
    required this.activityLabel,
    this.isDemoSimulated = false,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final int durationSeconds;

  @HiveField(2)
  final DateTime completedAt;

  @HiveField(3)
  final String activityLabel;

  @HiveField(4, defaultValue: false)
  final bool isDemoSimulated;

  Duration get duration => Duration(seconds: durationSeconds);
}
