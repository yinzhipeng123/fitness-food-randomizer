import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../controllers/entitlement_controller.dart';

/// Opens the strictly Debug-only Trial & IAP simulation sheet.
///
/// Compile-time guarded by [kDebugMode] and runtime guarded by
/// [EntitlementController.isDebugToolsAllowed] so Release builds never expose
/// any mock purchase or trial bypass capability.
Future<void> showDebugEntitlementSheet(
  BuildContext context,
  EntitlementController entitlementController,
) async {
  if (!kDebugMode || !entitlementController.isDebugToolsAllowed) {
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext sheetContext) {
      return _DebugEntitlementSheetContent(controller: entitlementController);
    },
  );
}

class _DebugEntitlementSheetContent extends StatelessWidget {
  const _DebugEntitlementSheetContent({required this.controller});

  final EntitlementController controller;

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode || !controller.isDebugToolsAllowed) {
      return const SizedBox.shrink();
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme scheme = theme.colorScheme;
        final snap = controller.snapshot;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.bug_report_outlined,
                      color: scheme.tertiary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Debug 试用与内购测试面板',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '仅 Debug 构建可见 · 与正式 StoreKit 权益完全隔离',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onTertiaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '当前状态：${snap.accessState.code}'
                        '${snap.isDebugSimulationActive ? '（Debug 模拟中）' : '（真实状态）'}'
                        '${snap.remainingTrialDaysCeil > 0 ? ' · 剩余 ${snap.remainingTrialDaysCeil} 天' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onTertiaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _DebugActionTile(
                  key: const Key('debug_sim_first_install'),
                  icon: Icons.restart_alt_rounded,
                  title: '模拟首次安装',
                  subtitle: '重置为 NOT_STARTED，展示首次启动试用介绍页',
                  onTap: () {
                    controller.debugSimulateFirstInstall();
                    Navigator.of(context).pop();
                  },
                ),
                _DebugActionTile(
                  key: const Key('debug_sim_trial_day1'),
                  icon: Icons.looks_one_outlined,
                  title: '模拟试用第 1 天',
                  subtitle: 'TRIAL_ACTIVE（剩余约 7 天），可正常进入首页',
                  onTap: () {
                    controller.debugSimulateTrialDay1();
                    Navigator.of(context).pop();
                  },
                ),
                _DebugActionTile(
                  key: const Key('debug_sim_trial_day6'),
                  icon: Icons.looks_6_outlined,
                  title: '模拟试用第 6 天',
                  subtitle: 'TRIAL_ACTIVE（已用 5 天 6 小时，剩余约 2 天）',
                  onTap: () {
                    controller.debugSimulateTrialDay6();
                    Navigator.of(context).pop();
                  },
                ),
                _DebugActionTile(
                  key: const Key('debug_sim_trial_expired'),
                  icon: Icons.lock_clock_outlined,
                  title: '模拟试用到期',
                  subtitle: 'TRIAL_EXPIRED（超过 168 小时），全屏锁定首页',
                  onTap: () {
                    controller.debugSimulateTrialExpired();
                    Navigator.of(context).pop();
                  },
                ),
                _DebugActionTile(
                  key: const Key('debug_sim_purchase_success'),
                  icon: Icons.verified_rounded,
                  title: '模拟购买成功',
                  subtitle: '触发模拟非消耗型购买 -> PRO_UNLOCKED（隔离态）',
                  onTap: () async {
                    Navigator.of(context).pop();
                    await controller.debugSimulatePurchaseSuccess();
                  },
                ),
                _DebugActionTile(
                  key: const Key('debug_sim_purchase_failure'),
                  icon: Icons.error_outline_rounded,
                  title: '模拟购买失败',
                  subtitle: '在到期锁定页触发失败提示，保持锁定状态',
                  onTap: () async {
                    Navigator.of(context).pop();
                    await controller.debugSimulatePurchaseFailure();
                  },
                ),
                _DebugActionTile(
                  key: const Key('debug_sim_restore_purchase'),
                  icon: Icons.restore_rounded,
                  title: '模拟恢复购买',
                  subtitle: '触发模拟恢复流程 -> PRO_UNLOCKED（隔离态）',
                  onTap: () async {
                    Navigator.of(context).pop();
                    await controller.debugSimulateRestorePurchase();
                  },
                ),
                if (snap.isDebugSimulationActive) ...<Widget>[
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('debug_exit_simulation'),
                      onPressed: () async {
                        Navigator.of(context).pop();
                        await controller.debugExitSimulation();
                      },
                      icon: const Icon(Icons.undo_rounded),
                      label: const Text('退出模拟，恢复真实 StoreKit / 本地状态'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DebugActionTile extends StatelessWidget {
  const _DebugActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(title, style: theme.textTheme.titleMedium),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
