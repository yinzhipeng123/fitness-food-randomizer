import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/daily_nutrition_targets.dart';
import '../../../domain/entities/entitlement.dart';
import '../../../domain/entities/food.dart';
import '../../../domain/entities/user_profile.dart';
import '../../controllers/app_controller.dart';
import '../../controllers/entitlement_controller.dart';
import '../../widgets/debug_entitlement_sheet.dart';
import '../entitlement/privacy_policy_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.controller,
    required this.entitlementController,
  });

  final AppController controller;
  final EntitlementController entitlementController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        controller,
        entitlementController,
      ]),
      builder: (BuildContext context, _) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme scheme = theme.colorScheme;
        final UserProfile profile = controller.profile;
        final DailyNutritionTargets dailyTargets =
            controller.dailyNutritionTargets;
        final EntitlementSnapshot entitlementSnap =
            entitlementController.snapshot;

        final Map<String, Food> foodById = <String, Food>{
          for (final Food f in controller.approvedFoods) f.id: f,
        };

        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
            children: <Widget>[
              Text('我的', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text(
                '个人资料仅保存在本机，用于计算单次参考食用量与过滤过敏食材',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),

              // 1. Body metrics
              _SectionTitle(title: '身体基础数据'),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  '生理性别',
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                              Text(
                                profile.sex.label,
                                key: const Key('profile_sex_value'),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              for (final BiologicalSex s
                                  in BiologicalSex.values)
                                ChoiceChip(
                                  key: Key('profile_sex_${s.code}'),
                                  label: Text(s.label),
                                  selected: profile.sex == s,
                                  onSelected: (_) => controller.updateProfile(
                                    profile.copyWith(sex: s),
                                  ),
                                ),
                            ],
                          ),
                          if (profile.sex ==
                              BiologicalSex.unspecified) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              '补充性别后，基础代谢（BMR）与每日热量计算将更贴合，不再使用中性保守估算。',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16, height: 1),
                    _MetricTile(
                      label: '体重',
                      value: '${profile.weightKg.toStringAsFixed(1)} kg',
                      onTap: () => _editDoubleMetric(
                        context: context,
                        title: '设置体重（kg）',
                        initialValue: profile.weightKg,
                        min: 30,
                        max: 180,
                        unit: 'kg',
                        onSaved: (double v) => controller.updateProfile(
                          profile.copyWith(weightKg: v),
                        ),
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    _MetricTile(
                      label: '身高',
                      value: '${profile.heightCm.toStringAsFixed(0)} cm',
                      onTap: () => _editDoubleMetric(
                        context: context,
                        title: '设置身高（cm）',
                        initialValue: profile.heightCm,
                        min: 120,
                        max: 230,
                        unit: 'cm',
                        onSaved: (double v) => controller.updateProfile(
                          profile.copyWith(heightCm: v),
                        ),
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    _MetricTile(
                      label: '年龄',
                      value: '${profile.age} 岁',
                      onTap: () => _editIntMetric(
                        context: context,
                        title: '设置年龄（岁）',
                        initialValue: profile.age,
                        min: 12,
                        max: 95,
                        unit: '岁',
                        onSaved: (int v) =>
                            controller.updateProfile(profile.copyWith(age: v)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 2. Fitness goal & training schedule
              _SectionTitle(title: '健身目标与训练习惯'),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('当前健身目标', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 10),
                      for (final FitnessGoal goal in FitnessGoal.values) ...<Widget>[
                        _GoalOptionTile(
                          goal: goal,
                          selected: profile.fitnessGoal == goal,
                          onTap: () => controller.updateProfile(
                            profile.copyWith(fitnessGoal: goal),
                          ),
                        ),
                        if (goal != FitnessGoal.values.last)
                          const SizedBox(height: 8),
                      ],
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 12),
                      _StepperRow(
                        label: '每周训练频率',
                        valueText: '${profile.weeklyWorkouts} 次/周',
                        canDecrement: profile.weeklyWorkouts > 0,
                        canIncrement: profile.weeklyWorkouts < 7,
                        onDecrement: () => controller.updateProfile(
                          profile.copyWith(
                            weeklyWorkouts: profile.weeklyWorkouts - 1,
                          ),
                        ),
                        onIncrement: () => controller.updateProfile(
                          profile.copyWith(
                            weeklyWorkouts: profile.weeklyWorkouts + 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _StepperRow(
                        label: '每日用餐次数',
                        valueText: '${profile.mealsPerDay} 餐/天',
                        canDecrement: profile.mealsPerDay > 2,
                        canIncrement: profile.mealsPerDay < 6,
                        onDecrement: () => controller.updateProfile(
                          profile.copyWith(
                            mealsPerDay: profile.mealsPerDay - 1,
                          ),
                        ),
                        onIncrement: () => controller.updateProfile(
                          profile.copyWith(
                            mealsPerDay: profile.mealsPerDay + 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('日常活动水平', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final ActivityLevel level
                              in ActivityLevel.values)
                            ChoiceChip(
                              label: Text(level.label),
                              selected: profile.activityLevel == level,
                              onSelected: (_) => controller.updateProfile(
                                profile.copyWith(activityLevel: level),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        profile.activityLevel.description,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 2.5 Live Daily Nutrition Targets Summary
              _SectionTitle(title: '每日参考营养目标（动态计算）'),
              const SizedBox(height: 8),
              _DailyTargetsSummaryCard(targets: dailyTargets),
              const SizedBox(height: 18),

              // 2.6 Explicit Special Population & Safety Protection
              _SectionTitle(title: '安全与特殊人群保护'),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: dailyTargets.isConservativeMode
                              ? scheme.tertiaryContainer
                              : scheme.primaryContainer.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          dailyTargets.isConservativeMode
                              ? '当前已启用保守参考模式：${dailyTargets.conservativeReasons.map((ConservativeModeReason r) => r.label).join('、')}'
                              : '当前适用标准健康成年人动态计算（年龄 ${profile.age} 岁，BMI ${dailyTargets.bmi.toStringAsFixed(1)}）。未满 18 岁、超过 65 岁或体重明显偏低/偏高会自动启用保护。',
                          key: const Key('profile_safety_mode_banner'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: dailyTargets.isConservativeMode
                                ? scheme.onTertiaryContainer
                                : scheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        key: const Key('profile_pregnant_switch'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '孕期或哺乳期',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '开启后停止使用普通健身增肌/减脂强化系数，切换为温和保守参考。',
                          style: theme.textTheme.bodySmall,
                        ),
                        value: profile.isPregnantOrLactating,
                        onChanged: (bool val) => controller.updateProfile(
                          profile.copyWith(
                            isPregnantOrLactating: val,
                            isSpecialPopulation: val
                                ? false
                                : profile.isSpecialPopulation,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        key: const Key('profile_medical_switch'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '慢性病或医嘱饮食需求',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '如存在肾脏疾病、糖尿病、痛风急性期或医生定制饮食限制，建议开启并遵医嘱。',
                          style: theme.textTheme.bodySmall,
                        ),
                        value: profile.hasMedicalDietaryRestriction,
                        onChanged: (bool val) => controller.updateProfile(
                          profile.copyWith(
                            hasMedicalDietaryRestriction: val,
                            isSpecialPopulation: val
                                ? false
                                : profile.isSpecialPopulation,
                          ),
                        ),
                      ),
                      if (profile.isSpecialPopulation &&
                          !profile.isPregnantOrLactating &&
                          !profile.hasMedicalDietaryRestriction) ...<Widget>[
                        const Divider(height: 1),
                        SwitchListTile(
                          key: const Key('profile_legacy_special_switch'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '旧版手动特殊人群保护开关（已开启）',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '如你属于健康成年人且之前误触开启，关闭后将立即恢复标准动态营养计算。',
                            style: theme.textTheme.bodySmall,
                          ),
                          value: profile.isSpecialPopulation,
                          onChanged: (bool val) => controller.updateProfile(
                            profile.copyWith(isSpecialPopulation: val),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 3. Allergens & food filters
              _SectionTitle(title: '过敏原与食材过滤'),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('食物过敏原（严格排除）', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        '勾选后，所有含对应过敏原的食材将自动从随机推荐中过滤。',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final MapEntry<String, String> entry
                              in AppConstants.allergenLabels.entries)
                            FilterChip(
                              label: Text(entry.value),
                              selected: profile.allergens.contains(entry.key),
                              onSelected: (bool selected) {
                                final List<String> next = List<String>.from(
                                  profile.allergens,
                                );
                                if (selected) {
                                  if (!next.contains(entry.key)) {
                                    next.add(entry.key);
                                  }
                                } else {
                                  next.remove(entry.key);
                                }
                                controller.updateProfile(
                                  profile.copyWith(allergens: next),
                                );
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 12),

                      // Disliked foods
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '不喜欢的食材（降低随机概率）',
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  '已选 ${profile.dislikedFoodIds.length} 项',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => _openFoodPickerSheet(
                              context: context,
                              title: '管理不喜欢的食材',
                              subtitle: '标记后将大幅降低随机概率，但仍可在食材库查看。',
                              selectedIds: profile.dislikedFoodIds.toSet(),
                              onToggle: controller.toggleDislikedFood,
                            ),
                            child: const Text('管理'),
                          ),
                        ],
                      ),
                      if (profile.dislikedFoodIds.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final String id in profile.dislikedFoodIds)
                              InputChip(
                                label: Text(foodById[id]?.nameZh ?? id),
                                onDeleted: () =>
                                    controller.toggleDislikedFood(id),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 12),

                      // Excluded foods
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '排除食材（完全不随机）',
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  '已排除 ${profile.excludedFoodIds.length} 项',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => _openFoodPickerSheet(
                              context: context,
                              title: '管理排除食材',
                              subtitle: '加入排除列表的食材将彻底不会在随机推荐中出现。',
                              selectedIds: profile.excludedFoodIds.toSet(),
                              onToggle: controller.toggleExcludedFood,
                            ),
                            child: const Text('管理'),
                          ),
                        ],
                      ),
                      if (profile.excludedFoodIds.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final String id in profile.excludedFoodIds)
                              InputChip(
                                label: Text(foodById[id]?.nameZh ?? id),
                                onDeleted: () =>
                                    controller.toggleExcludedFood(id),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 4. Appearance
              _SectionTitle(title: '界面外观'),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final AppThemePreference pref
                          in AppThemePreference.values)
                        ChoiceChip(
                          label: Text(pref.label),
                          selected: profile.themePreference == pref,
                          onSelected: (_) => controller.updateProfile(
                            profile.copyWith(themePreference: pref),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 5. Trial & Lifetime Pro Entitlement
              _SectionTitle(title: '试用与永久解锁'),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            entitlementSnap.accessState ==
                                    AccessState.proUnlocked
                                ? Icons.verified_rounded
                                : Icons.schedule_rounded,
                            size: 20,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entitlementSnap.accessState ==
                                      AccessState.proUnlocked
                                  ? (entitlementSnap.isDebugSimulationActive
                                        ? '永久 Pro 已解锁（Debug 模拟）'
                                        : '永久 Pro 已解锁')
                                  : entitlementSnap.remainingTrialBadgeText,
                              key: const Key('profile_entitlement_status'),
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entitlementSnap.accessState == AccessState.proUnlocked
                            ? '你已拥有一次性买断的永久使用权限，无任何后续订阅扣费。'
                            : (entitlementSnap.proProduct != null
                                  ? '试用期间开放全部功能，不会自动扣费。一次性永久解锁价格：${entitlementSnap.proProduct!.formattedPrice}。'
                                  : '试用期间开放全部功能，不会自动扣费。到期后可通过 App Store 一次性购买永久解锁。'),
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (entitlementSnap.lastErrorMessage != null) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          entitlementSnap.lastErrorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.error,
                          ),
                        ),
                      ] else if (entitlementSnap.lastStatusMessage !=
                          null) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          entitlementSnap.lastStatusMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.primary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      if (entitlementSnap.accessState !=
                          AccessState.proUnlocked) ...<Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: FilledButton(
                                key: const Key('profile_unlock_pro_button'),
                                onPressed:
                                    entitlementSnap.isPurchaseInProgress ||
                                        entitlementSnap.isRestoring
                                    ? null
                                    : () => entitlementController.purchasePro(),
                                child: Text(
                                  entitlementSnap.isPurchaseInProgress
                                      ? '处理中…'
                                      : '永久解锁',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                key: const Key('profile_restore_button'),
                                onPressed:
                                    entitlementSnap.isPurchaseInProgress ||
                                        entitlementSnap.isRestoring
                                    ? null
                                    : () => entitlementController
                                          .restorePurchases(),
                                child: Text(
                                  entitlementSnap.isRestoring
                                      ? '恢复中…'
                                      : '恢复购买',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: const Key('profile_privacy_policy_button'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const PrivacyAndPurchasePolicyPage(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.description_outlined, size: 18),
                          label: const Text('查看隐私政策与购买说明'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 6. Privacy & Local Data Management
              _SectionTitle(title: '数据与隐私说明'),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.shield_outlined,
                            size: 20,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '100% 本地离线 · 零数据上传',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '本应用无需注册登录，不连接任何自建服务器，不接入广告 SDK 或第三方行为追踪 SDK。'
                        '你的身体资料、过敏设置、收藏列表（${controller.favoriteIds.length} 项）和最近随机历史'
                        '（${controller.recentHistory.length} 条）均只保存在当前设备本地；仅购买或恢复永久 Pro 时与 Apple App Store 通信。',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        AppConstants.standardNutritionDisclaimer,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('clear_local_data_button'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: scheme.error,
                            side: BorderSide(
                              color: scheme.error.withValues(alpha: 0.5),
                            ),
                          ),
                          onPressed: () => _confirmClearData(context),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('清除本机个人数据'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (kDebugMode &&
                  entitlementController.isDebugToolsAllowed) ...<Widget>[
                const SizedBox(height: 18),
                _SectionTitle(title: '开发测试（仅 Debug 构建可见）'),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    key: const Key('profile_debug_panel_button'),
                    leading: Icon(
                      Icons.bug_report_outlined,
                      color: scheme.tertiary,
                    ),
                    title: const Text('试用与内购模拟面板'),
                    subtitle: Text(
                      '当前状态：${entitlementSnap.accessState.code}'
                      '${entitlementSnap.isDebugSimulationActive ? '（隔离模拟中）' : '（真实状态）'}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showDebugEntitlementSheet(
                      context,
                      entitlementController,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _editDoubleMetric({
    required BuildContext context,
    required String title,
    required double initialValue,
    required double min,
    required double max,
    required String unit,
    required ValueChanged<double> onSaved,
  }) async {
    final TextEditingController textCtrl = TextEditingController(
      text: initialValue.toStringAsFixed(initialValue % 1 == 0 ? 0 : 1),
    );
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: textCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              suffixText: unit,
              helperText: '建议范围 ${min.toInt()}–${max.toInt()} $unit',
            ),
            autofocus: true,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final double? parsed = double.tryParse(textCtrl.text.trim());
                if (parsed != null && parsed > 0) {
                  onSaved(parsed.clamp(min, max));
                }
                Navigator.of(dialogContext).pop();
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
    textCtrl.dispose();
  }

  Future<void> _editIntMetric({
    required BuildContext context,
    required String title,
    required int initialValue,
    required int min,
    required int max,
    required String unit,
    required ValueChanged<int> onSaved,
  }) async {
    final TextEditingController textCtrl = TextEditingController(
      text: initialValue.toString(),
    );
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: textCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              suffixText: unit,
              helperText: '范围 $min–$max $unit',
            ),
            autofocus: true,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final int? parsed = int.tryParse(textCtrl.text.trim());
                if (parsed != null && parsed > 0) {
                  onSaved(parsed.clamp(min, max));
                }
                Navigator.of(dialogContext).pop();
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
    textCtrl.dispose();
  }

  Future<void> _openFoodPickerSheet({
    required BuildContext context,
    required String title,
    required String subtitle,
    required Set<String> selectedIds,
    required Future<void> Function(String foodId) onToggle,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return ListenableBuilder(
          listenable: controller,
          builder: (BuildContext ctx, _) {
            final Set<String> liveSelected = title.contains('排除')
                ? controller.profile.excludedFoodIds.toSet()
                : controller.profile.dislikedFoodIds.toSet();
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              builder: (_, ScrollController scrollCtrl) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(title, style: Theme.of(ctx).textTheme.titleLarge),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Divider(),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollCtrl,
                        itemCount: controller.approvedFoods.length,
                        itemBuilder: (_, int idx) {
                          final Food f = controller.approvedFoods[idx];
                          final bool checked = liveSelected.contains(f.id);
                          return CheckboxListTile(
                            value: checked,
                            title: Text(f.nameZh),
                            subtitle: Text(
                              controller.categoryNameFor(f.primaryCategoryId),
                            ),
                            onChanged: (_) => onToggle(f.id),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _confirmClearData(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('确认清除本机个人数据？'),
          content: const Text(
            '此操作将重置你的身体资料、过敏原与排除设置，并清空收藏列表和最近 20 条随机历史。内置食材库不受影响。',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('确认清除'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await controller.clearAllLocalData();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已清除本机个人资料、收藏与随机历史')),
      );
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}

class _DailyTargetsSummaryCard extends StatelessWidget {
  const _DailyTargetsSummaryCard({required this.targets});

  final DailyNutritionTargets targets;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Card(
      key: const Key('profile_daily_targets_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '目标：${targets.goal.label} · 建议热量 '
              '${targets.energyMinKcal.round()}–${targets.energyMaxKcal.round()} kcal/天',
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(targets.strategySummary, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _TargetStatPill(
                  label: '基础代谢 BMR',
                  value: '${targets.bmrKcal.round()} kcal',
                ),
                _TargetStatPill(
                  label: '总消耗 TDEE',
                  value: '${targets.tdeeKcal.round()} kcal',
                ),
                _TargetStatPill(
                  label: 'BMI',
                  value: targets.bmi.toStringAsFixed(1),
                ),
                _TargetStatPill(
                  label: '每日蛋白质',
                  value: '${targets.proteinGrams.round()} g',
                  highlighted: true,
                ),
                _TargetStatPill(
                  label: '每日脂肪',
                  value: '${targets.fatGrams.round()} g',
                ),
                _TargetStatPill(
                  label: '每日碳水',
                  value: '${targets.carbsGrams.round()} g',
                ),
              ],
            ),
            if (targets.safetyNotices.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final String notice in targets.safetyNotices)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '• $notice',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onTertiaryContainer,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              '计算依据：${targets.formulaReference}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetStatPill extends StatelessWidget {
  const _TargetStatPill({
    required this.label,
    required this.value,
    this.highlighted = false,
  });

  final String label;
  final String value;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: highlighted
            ? scheme.primaryContainer
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlighted ? scheme.primary.withValues(alpha: 0.35) : scheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              color: highlighted ? scheme.primary : scheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListTile(
      title: Text(label, style: theme.textTheme.bodyLarge),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _GoalOptionTile extends StatelessWidget {
  const _GoalOptionTile({
    required this.goal,
    required this.selected,
    required this.onTap,
  });

  final FitnessGoal goal;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Material(
      color: selected
          ? scheme.primaryContainer.withValues(alpha: 0.7)
          : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(goal.label, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(goal.description, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.valueText,
    required this.canDecrement,
    required this.canIncrement,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final String valueText;
  final bool canDecrement;
  final bool canIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
        IconButton(
          onPressed: canDecrement ? onDecrement : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        Text(
          valueText,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        IconButton(
          onPressed: canIncrement ? onIncrement : null,
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ],
    );
  }
}
