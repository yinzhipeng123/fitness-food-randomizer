import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../domain/entities/entitlement.dart';
import '../../controllers/entitlement_controller.dart';
import '../../widgets/debug_entitlement_sheet.dart';
import 'privacy_policy_page.dart';

/// Full-screen mandatory paywall displayed when the 168-hour trial has expired
/// (`TRIAL_EXPIRED`).
///
/// Mounted inside an isolated root Gate Navigator so back buttons, swipe-back
/// gestures, deep links, or app restarts cannot bypass it. Local user history,
/// favorites, and profile settings remain completely intact.
class TrialExpiredPaywallPage extends StatelessWidget {
  const TrialExpiredPaywallPage({
    super.key,
    required this.entitlementController,
  });

  final EntitlementController entitlementController;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: ListenableBuilder(
        listenable: entitlementController,
        builder: (BuildContext context, _) {
          final ThemeData theme = Theme.of(context);
          final ColorScheme scheme = theme.colorScheme;
          final EntitlementSnapshot snap = entitlementController.snapshot;
          final StoreProductInfo? product = snap.proProduct;
          final bool isBusy = snap.isPurchaseInProgress || snap.isRestoring;

          return Scaffold(
            body: SafeArea(
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
                    child: Row(
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.tertiaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Pro 永久买断',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.onTertiaryContainer,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (kDebugMode &&
                            entitlementController.isDebugToolsAllowed)
                          TextButton.icon(
                            key: const Key('paywall_debug_button'),
                            onPressed: () => showDebugEntitlementSheet(
                              context,
                              entitlementController,
                            ),
                            icon: const Icon(
                              Icons.bug_report_outlined,
                              size: 18,
                            ),
                            label: const Text('Debug'),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      children: <Widget>[
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: scheme.tertiaryContainer,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            Icons.lock_outline_rounded,
                            size: 32,
                            color: scheme.onTertiaryContainer,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text('试用已结束', style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 6),
                        Text(
                          '7 天免费体验已到期',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '你的个人身体参数、收藏食材与随机历史已完整保留在本地，解锁 Pro 后立即可继续使用。',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 18),

                        // Price card (strictly sourced from App Store / StoreKit)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Icon(
                                      Icons.workspace_premium_outlined,
                                      color: scheme.primary,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '一次性购买，永久使用',
                                        style: theme.textTheme.titleLarge,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (snap.isLoadingProduct) ...<Widget>[
                                  Row(
                                    children: <Widget>[
                                      SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: scheme.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          '正在从 App Store 获取实时价格…',
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else if (product != null) ...<Widget>[
                                  Text(
                                    product.formattedPrice,
                                    key: const Key('paywall_price_text'),
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                          color: scheme.primary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    product.isStoreLive
                                        ? 'App Store 一次性买断 · 非自动续费订阅 · 不会自动扣费'
                                        : '当前为 Debug 模拟价格（非正式 App Store 扣费）',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ] else ...<Widget>[
                                  Text(
                                    snap.productQueryStatus ==
                                            ProductQueryStatus.notFound
                                        ? '暂未获取到 App Store 商品价格'
                                        : '无法连接 App Store 获取实时价格',
                                    key: const Key('paywall_price_unavailable'),
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(color: scheme.error),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    snap.productQueryStatus ==
                                            ProductQueryStatus.notFound
                                        ? 'App Store Connect 商品（com.yinzhipeng.fitnessfood.pro）尚未就绪或仍在同步中。'
                                        : '请检查网络连接或设备应用内购买权限后重试。',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    key: const Key('retry_price_button'),
                                    onPressed: isBusy
                                        ? null
                                        : () => entitlementController
                                              .retryLoadProduct(),
                                    icon: const Icon(
                                      Icons.refresh_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('重新获取 App Store 价格'),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                const Divider(),
                                const SizedBox(height: 12),
                                const _FeatureBullet(
                                  text: '永久开放首页随机、食材库、收藏抽签与全部营养详情',
                                ),
                                const SizedBox(height: 8),
                                const _FeatureBullet(
                                  text: '非消耗型一次性买断，不采用自动续费订阅，无后续月费',
                                ),
                                const SizedBox(height: 8),
                                const _FeatureBullet(
                                  text: '换机或重装后可通过原 Apple 账户随时「恢复购买」',
                                ),
                              ],
                            ),
                          ),
                        ),

                        if (snap.trialRecord.clockTamperDetected) ...<Widget>[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: scheme.tertiaryContainer,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              '检测到设备系统时间曾被向前回调，已按累计使用时间判定试用期状态。',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onTertiaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Bottom action dock
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor,
                      border: Border(
                        top: BorderSide(color: scheme.outlineVariant, width: 1),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (snap.lastErrorMessage != null) ...<Widget>[
                          _PaywallFeedbackBanner(
                            key: const Key('paywall_error_banner'),
                            message: snap.lastErrorMessage!,
                            isError: true,
                          ),
                          const SizedBox(height: 10),
                        ] else if (snap.lastStatusMessage != null) ...<Widget>[
                          _PaywallFeedbackBanner(
                            key: const Key('paywall_status_banner'),
                            message: snap.lastStatusMessage!,
                            isError: false,
                          ),
                          const SizedBox(height: 10),
                        ],
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const Key('unlock_pro_button'),
                            onPressed: isBusy
                                ? null
                                : () => entitlementController.purchasePro(),
                            child: Text(
                              snap.isPurchaseInProgress
                                  ? '正在连接 App Store…'
                                  : product != null
                                  ? '永久解锁（${product.formattedPrice}）'
                                  : '永久解锁',
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            key: const Key('restore_purchase_button'),
                            onPressed: isBusy
                                ? null
                                : () =>
                                      entitlementController.restorePurchases(),
                            child: Text(
                              snap.isRestoring ? '正在恢复购买…' : '恢复购买',
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          key: const Key('privacy_policy_button'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const PrivacyAndPurchasePolicyPage(),
                              ),
                            );
                          },
                          child: const Text('隐私政策与购买说明'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FeatureBullet extends StatelessWidget {
  const _FeatureBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(Icons.check_rounded, size: 18, color: scheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}

class _PaywallFeedbackBanner extends StatelessWidget {
  const _PaywallFeedbackBanner({
    super.key,
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? scheme.errorContainer : scheme.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        style: TextStyle(
          fontSize: 13,
          color: isError ? scheme.onErrorContainer : scheme.onPrimaryContainer,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
