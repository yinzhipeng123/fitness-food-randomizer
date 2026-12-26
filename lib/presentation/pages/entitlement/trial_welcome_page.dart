import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../domain/entities/entitlement.dart';
import '../../controllers/entitlement_controller.dart';
import '../../widgets/debug_entitlement_sheet.dart';
import 'privacy_policy_page.dart';

/// First-launch 7-day trial introduction page (`NOT_STARTED`).
///
/// The 168-hour timer does NOT start until the user explicitly taps
/// 「开始 7 天免费体验」.
class TrialWelcomePage extends StatelessWidget {
  const TrialWelcomePage({super.key, required this.entitlementController});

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

          final String priceDisclosure = product != null
              ? '试用结束后如需继续使用，可通过一次性购买永久解锁（App Store 当前显示价格：${product.formattedPrice}），非自动续费订阅。'
              : '试用结束后如需继续使用，需通过 App Store 一次性购买永久解锁，具体价格以 App Store 实时显示为准，非自动续费订阅。';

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
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '7 天完整免费体验',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (kDebugMode &&
                            entitlementController.isDebugToolsAllowed)
                          TextButton.icon(
                            key: const Key('welcome_debug_button'),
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
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                      children: <Widget>[
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            Icons.eco_rounded,
                            size: 34,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '欢迎使用「今天吃点啥」',
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '免费体验全部功能 7 天',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '面向健身人群的纯离线健康单食材随机推荐，无需注册账号，点击下方按钮后正式开始连续 168 小时免费体验。',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 18),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: const <Widget>[
                                _BenefitRow(
                                  icon: Icons.check_circle_outline_rounded,
                                  title: '免费体验全部功能 7 天',
                                  subtitle: '完整开放随机推荐、食材库、收藏、营养详情与个性化参考份量。',
                                ),
                                SizedBox(height: 14),
                                _BenefitRow(
                                  icon: Icons.credit_card_off_rounded,
                                  title: '无需绑定付款方式 · 不会自动扣费',
                                  subtitle: '不采用自动续费订阅，体验期间无任何隐性扣费。',
                                ),
                                SizedBox(height: 14),
                                _BenefitRow(
                                  icon: Icons.lock_open_rounded,
                                  title: '一次性购买永久解锁',
                                  subtitle: '到期后必须购买才能继续使用，买断后永久拥有全部功能。',
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '试用与买断透明说明',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '• 到期后必须购买才能继续使用：首页随机、食材库、收藏与营养详情将被锁定。\n'
                                '• 试用到期不会删除你在本机保存的个人资料、收藏与随机历史。\n'
                                '• $priceDisclosure',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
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
                          _MessageBanner(
                            message: snap.lastErrorMessage!,
                            isError: true,
                          ),
                          const SizedBox(height: 10),
                        ] else if (snap.lastStatusMessage != null) ...<Widget>[
                          _MessageBanner(
                            message: snap.lastStatusMessage!,
                            isError: false,
                          ),
                          const SizedBox(height: 10),
                        ],
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const Key('start_trial_button'),
                            onPressed: snap.isRestoring
                                ? null
                                : () =>
                                      entitlementController.startSevenDayTrial(),
                            child: const Text('开始 7 天免费体验'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          children: <Widget>[
                            TextButton(
                              key: const Key('welcome_restore_button'),
                              onPressed: snap.isRestoring
                                  ? null
                                  : () => entitlementController
                                        .restorePurchases(),
                              child: Text(
                                snap.isRestoring ? '正在恢复购买…' : '已购买？恢复购买',
                              ),
                            ),
                            TextButton(
                              key: const Key('welcome_privacy_button'),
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

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: scheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(subtitle, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.message, required this.isError});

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
