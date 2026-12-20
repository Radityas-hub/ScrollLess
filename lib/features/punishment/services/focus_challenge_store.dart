import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';

// Penyimpanan lokal menggunakan Hive CE untuk mencatat seluruh sesi Focus Challenge yang sudah selesai.
class FocusChallengeStore {
  FocusChallengeStore(this._box);

  static const defaultBoxName = 'focus_challenges';

  final Box<FocusChallengeSession> _box;

  static Future<FocusChallengeStore> open({
    String boxName = defaultBoxName,
  }) async {
    final box = await Hive.openBox<FocusChallengeSession>(boxName);
    return FocusChallengeStore(box);
  }

  Future<void> save(FocusChallengeSession session) =>
      _box.put(session.id, session);

  FocusChallengeSession? getById(String id) => _box.get(id);

  List<FocusChallengeSession> listDesc({bool includeDemo = false}) {
    final items =
        _box.values
            .where((session) => includeDemo || !session.isDemoSimulated)
            .toList()
          ..sort((a, b) {
            final byTime = b.completedAt.compareTo(a.completedAt);
            return byTime != 0 ? byTime : b.id.compareTo(a.id);
          });
    return items;
  }

  int countAll({bool includeDemo = false}) {
    return _box.values
        .where((session) => includeDemo || !session.isDemoSimulated)
        .length;
  }

  int countForDate(DateTime date, {bool includeDemo = false}) {
    return _box.values.where((session) {
      if (!includeDemo && session.isDemoSimulated) return false;
      final completed = session.completedAt;
      return completed.year == date.year &&
          completed.month == date.month &&
          completed.day == date.day;
    }).length;
  }

  Future<void> clear() => _box.clear();
}
