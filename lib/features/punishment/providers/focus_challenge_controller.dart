import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/config/app_config.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/features/punishment/providers/punishment_providers.dart';

enum FocusChallengeStatus { idle, running, paused, completed }

class FocusDurationPreset {
  const FocusDurationPreset({required this.label, required this.seconds});

  final String label;
  final int seconds;
}

const focusDurationPresets = <FocusDurationPreset>[
  FocusDurationPreset(label: '1m', seconds: 60),
  FocusDurationPreset(label: '5m', seconds: 300),
  FocusDurationPreset(label: '10m', seconds: 600),
  FocusDurationPreset(label: '15m', seconds: 900),
];

const demoFocusDurationPreset = FocusDurationPreset(label: '15s', seconds: 15);

const focusActivityOptions = <String>[
  'Breathe & reset',
  'Stretch & hydrate',
  'Eyes off screen',
];

class FocusChallengeState {
  const FocusChallengeState({
    this.status = FocusChallengeStatus.idle,
    this.totalSeconds = 300,
    this.remainingSeconds = 300,
    this.activityLabel = 'Breathe & reset',
    this.lastCompletedSession,
    this.saveError,
  });

  final FocusChallengeStatus status;
  final int totalSeconds;
  final int remainingSeconds;
  final String activityLabel;
  final FocusChallengeSession? lastCompletedSession;
  final String? saveError;

  double get progress {
    if (totalSeconds <= 0) return 1;
    final elapsed = totalSeconds - remainingSeconds;
    return (elapsed / totalSeconds).clamp(0, 1).toDouble();
  }

  String get formattedRemaining {
    final safeSeconds = remainingSeconds < 0 ? 0 : remainingSeconds;
    final minutes = safeSeconds ~/ 60;
    final seconds = safeSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  FocusChallengeState copyWith({
    FocusChallengeStatus? status,
    int? totalSeconds,
    int? remainingSeconds,
    String? activityLabel,
    FocusChallengeSession? lastCompletedSession,
    bool clearCompletedSession = false,
    String? saveError,
    bool clearSaveError = false,
  }) {
    return FocusChallengeState(
      status: status ?? this.status,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      activityLabel: activityLabel ?? this.activityLabel,
      lastCompletedSession: clearCompletedSession
          ? null
          : (lastCompletedSession ?? this.lastCompletedSession),
      saveError: clearSaveError ? null : (saveError ?? this.saveError),
    );
  }
}

// Controller ini mengelola status timer hitung mundur Focus Challenge serta menyimpan sesi yang selesai ke FocusChallengeStore.
class FocusChallengeController extends Notifier<FocusChallengeState> {
  Timer? _timer;

  @override
  FocusChallengeState build() {
    ref.onDispose(_cancelTimer);
    return const FocusChallengeState();
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void selectDuration(int seconds) {
    if (seconds <= 0) return;
    if (state.status == FocusChallengeStatus.running ||
        state.status == FocusChallengeStatus.paused) {
      return;
    }
    state = state.copyWith(
      status: FocusChallengeStatus.idle,
      totalSeconds: seconds,
      remainingSeconds: seconds,
      clearCompletedSession: true,
      clearSaveError: true,
    );
  }

  void selectActivity(String label) {
    if (label.trim().isEmpty) return;
    state = state.copyWith(activityLabel: label);
  }

  void start() {
    if (state.status == FocusChallengeStatus.running) return;
    _cancelTimer();
    final startRemaining = state.status == FocusChallengeStatus.completed
        ? state.totalSeconds
        : state.remainingSeconds;
    state = state.copyWith(
      status: FocusChallengeStatus.running,
      remainingSeconds: startRemaining,
      clearCompletedSession: true,
      clearSaveError: true,
    );
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(tick()),
    );
  }

  void pause() {
    if (state.status != FocusChallengeStatus.running) return;
    _cancelTimer();
    state = state.copyWith(status: FocusChallengeStatus.paused);
  }

  void resume() {
    if (state.status != FocusChallengeStatus.paused) return;
    _cancelTimer();
    state = state.copyWith(status: FocusChallengeStatus.running);
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(tick()),
    );
  }

  void reset() {
    _cancelTimer();
    state = state.copyWith(
      status: FocusChallengeStatus.idle,
      remainingSeconds: state.totalSeconds,
      clearCompletedSession: true,
      clearSaveError: true,
    );
  }

  Future<void> tick() async {
    if (state.status != FocusChallengeStatus.running) return;
    final next = state.remainingSeconds - 1;
    if (next > 0) {
      state = state.copyWith(remainingSeconds: next);
      return;
    }
    await _finishSession();
  }

  // Menyelesaikan sesi yang sedang berjalan secara langsung, berguna untuk pengujian terukur maupun simulasi cepat di mode demo.
  Future<void> completeNow() async {
    if (state.status != FocusChallengeStatus.running &&
        state.status != FocusChallengeStatus.paused) {
      return;
    }
    await _finishSession();
  }

  Future<void> _finishSession() async {
    _cancelTimer();
    final completedAt = ref.read(punishmentNowProvider)();
    final session = FocusChallengeSession(
      id: 'focus:${completedAt.microsecondsSinceEpoch}',
      durationSeconds: state.totalSeconds,
      completedAt: completedAt,
      activityLabel: state.activityLabel,
      isDemoSimulated: AppConfig.demoMode,
    );

    String? errorMessage;
    try {
      final store = await ref.read(focusChallengeStoreProvider.future);
      await store.save(session);
      ref.invalidate(focusChallengeListProvider);
      ref.invalidate(punishmentSummaryProvider);
    } catch (_) {
      errorMessage = 'Sesi selesai, tetapi gagal menyimpan ke riwayat lokal.';
    }

    state = state.copyWith(
      status: FocusChallengeStatus.completed,
      remainingSeconds: 0,
      lastCompletedSession: session,
      saveError: errorMessage,
      clearSaveError: errorMessage == null,
    );
  }
}

final focusChallengeControllerProvider =
    NotifierProvider<FocusChallengeController, FocusChallengeState>(
      FocusChallengeController.new,
    );
