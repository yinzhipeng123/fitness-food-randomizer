import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/entitlement_constants.dart';

/// Offline-accessible privacy policy and one-time purchase disclosure page.
class PrivacyAndPurchasePolicyPage extends StatelessWidget {
  const PrivacyAndPurchasePolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('隐私政策与购买说明')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: <Widget>[
            _PolicyCard(
              icon: Icons.shield_outlined,
              iconColor: scheme.primary,
              title: '一、隐私政策与离线数据保护',
              bullets: const <String>[
                '无需注册或登录账号，不收集姓名、手机号、邮箱等个人身份信息。',
                '核心食材随机、营养查询、收藏与个人身体参数计算均在设备本地离线完成，不向任何自建服务器上传数据。',
                '不接入任何广告 SDK、第三方行为统计或跨应用追踪 SDK。',
                '你的个人资料、过敏设置、收藏列表与最近 20 条随机历史仅保存在当前设备本地，试用到期锁定不会删除任何历史记录或设置。',
              ],
            ),
            const SizedBox(height: 14),
            _PolicyCard(
              icon: Icons.schedule_rounded,
              iconColor: scheme.primary,
              title: '二、7 天免费试用规则',
              bullets: const <String>[
                '首次启动展示试用说明，仅在你点击「开始 7 天免费体验」后才正式开始计时。',
                '试用期为连续 168 小时（7 天），期间开放本应用全部核心功能，无需绑定付款方式，也不会自动扣费。',
                '试用期满后将锁定首页、食材库、收藏与详情功能，需通过一次性购买解锁后方可继续使用。',
              ],
            ),
            const SizedBox(height: 14),
            _PolicyCard(
              icon: Icons.verified_outlined,
              iconColor: scheme.primary,
              title: '三、一次性购买永久解锁说明',
              bullets: const <String>[
                '本应用采用非消耗型应用内购买（商品标识：${EntitlementConstants.proProductId}），一次性付费即可永久解锁全部功能，非自动续费订阅。',
                '实际购买价格以 Apple App Store 实时展示价格为准，付款由你的 Apple 账户通过 Apple StoreKit 安全处理。',
                '更换设备或卸载重装后，使用原购买 Apple 账户点击「恢复购买」即可免费恢复永久 Pro 权益。',
                '如经由 Apple 办理退款或权益被撤销，系统在同步 StoreKit 交易状态后将自动取消 Pro 解锁状态。',
              ],
            ),
            const SizedBox(height: 14),
            _PolicyCard(
              icon: Icons.health_and_safety_outlined,
              iconColor: scheme.tertiary,
              title: '四、营养参考免责声明',
              bullets: const <String>[
                AppConstants.standardNutritionDisclaimer,
                '本应用仅推荐单一健康食材并提供营养知识参考，不生成菜谱，不提供医疗诊断或个体化临床饮食处方。',
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.bullets,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: 20, color: iconColor),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 10),
            for (final String item in bullets) ...<Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('•  ', style: theme.textTheme.bodyMedium),
                    Expanded(
                      child: Text(item, style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
