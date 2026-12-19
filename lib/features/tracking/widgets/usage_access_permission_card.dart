import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';
import 'package:scrollless/shared/widgets/permission_card.dart';

/// Kartu izin Usage Access untuk layar onboarding permissions.
class UsageAccessPermissionCard extends ConsumerStatefulWidget {
  const UsageAccessPermissionCard({super.key});

  @override
  ConsumerState<UsageAccessPermissionCard> createState() =>
      _UsageAccessPermissionCardState();
}

class _UsageAccessPermissionCardState
    extends ConsumerState<UsageAccessPermissionCard> {
  bool _requestAttempted = false;

  Future<void> _enable() async {
    await ref.read(usagePermissionProvider.notifier).request();
    if (!mounted) return;

    final granted = ref.read(usagePermissionProvider).value ?? false;
    if (!granted) {
      setState(() => _requestAttempted = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permission = ref.watch(usagePermissionProvider);
    final granted = permission.value ?? false;
    final needsSettings = _requestAttempted && !granted;

    return PermissionCard(
      key: const Key('usage-access-permission-card'),
      icon: Icons.query_stats_rounded,
      title: 'Usage Access Permission',
      description:
          'Allow ScrollLess to track daily screen time on monitored apps.',
      granted: granted,
      busy: permission.isLoading,
      enableLabel: needsSettings ? 'Open Settings' : 'Enable',
      deniedLabel: needsSettings ? 'Not granted yet' : 'Not enabled',
      onPressed: () => unawaited(_enable()),
    );
  }
}
