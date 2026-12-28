import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/user_profile.dart';
import '../../controllers/app_controller.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late double _weightKg;
  late double _heightCm;
  late int _age;
  late BiologicalSex _sex;
  late FitnessGoal _goal;
  late int _weeklyWorkouts;
  late ActivityLevel _activityLevel;
  late int _mealsPerDay;
  late Set<String> _allergens;

  @override
  void initState() {
    super.initState();
    final UserProfile p = widget.controller.profile;
    _weightKg = p.weightKg;
    _heightCm = p.heightCm;
    _age = p.age;
    _sex = p.sex;
    _goal = p.fitnessGoal;
    _weeklyWorkouts = p.weeklyWorkouts;
    _activityLevel = p.activityLevel;
    _mealsPerDay = p.mealsPerDay;
    _allergens = p.allergens.toSet();
  }

  Future<void> _submit() async {
    final UserProfile updated = widget.controller.profile.copyWith(
      weightKg: _weightKg,
      heightCm: _heightCm,
      age: _age,
      sex: _sex,
      fitnessGoal: _goal,
      weeklyWorkouts: _weeklyWorkouts,
      activityLevel: _activityLevel,
      mealsPerDay: _mealsPerDay,
      allergens: _allergens.toList(growable: false),
      hasCompletedOnboarding: true,
    );
    await widget.controller.completeOnboarding(updated);
  }

  Future<void> _skipWithDefaults() async {
    await widget.controller.completeOnboarding(widget.controller.profile);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      AppConstants.appName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('onboarding_skip_button'),
                    onPressed: _skipWithDefaults,
                    child: const Text('稍后填写'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: <Widget>[
                  Text(
                    '定制你的参考食用量',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '无需注册、完全离线。填写基础信息后，每次随机食材都会为你给出更贴合的参考份量，所有内容随时可在「我的」修改。',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('1. 基本参数', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 12),
                          Text('生理性别（用于精确计算基础代谢）', style: theme.textTheme.bodyLarge),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              for (final BiologicalSex s in BiologicalSex.values)
                                ChoiceChip(
                                  key: Key('onboarding_sex_${s.code}'),
                                  label: Text(s.label),
                                  selected: _sex == s,
                                  onSelected: (_) => setState(() => _sex = s),
                                ),
                            ],
                          ),
                          if (_sex == BiologicalSex.unspecified) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              '暂不填写将采用男女中性保守估算，随时可在「我的」补充。',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 12),
                          _SliderRow(
                            label: '体重',
                            valueLabel: '${_weightKg.round()} kg',
                            value: _weightKg,
                            min: 40,
                            max: 120,
                            divisions: 80,
                            onChanged: (double v) =>
                                setState(() => _weightKg = v.roundToDouble()),
                          ),
                          _SliderRow(
                            label: '身高',
                            valueLabel: '${_heightCm.round()} cm',
                            value: _heightCm,
                            min: 145,
                            max: 205,
                            divisions: 60,
                            onChanged: (double v) =>
                                setState(() => _heightCm = v.roundToDouble()),
                          ),
                          _SliderRow(
                            label: '年龄',
                            valueLabel: '$_age 岁',
                            value: _age.toDouble(),
                            min: 18,
                            max: 70,
                            divisions: 52,
                            onChanged: (double v) =>
                                setState(() => _age = v.round()),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('2. 当前健身目标', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              for (final FitnessGoal g in FitnessGoal.values)
                                ChoiceChip(
                                  label: Text(g.label),
                                  selected: _goal == g,
                                  onSelected: (_) => setState(() => _goal = g),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _goal.description,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          _SliderRow(
                            label: '每周训练频率',
                            valueLabel: '$_weeklyWorkouts 次',
                            value: _weeklyWorkouts.toDouble(),
                            min: 0,
                            max: 7,
                            divisions: 7,
                            onChanged: (double v) =>
                                setState(() => _weeklyWorkouts = v.round()),
                          ),
                          _SliderRow(
                            label: '每日用餐次数',
                            valueLabel: '$_mealsPerDay 餐',
                            value: _mealsPerDay.toDouble(),
                            min: 2,
                            max: 6,
                            divisions: 4,
                            onChanged: (double v) =>
                                setState(() => _mealsPerDay = v.round()),
                          ),
                          const SizedBox(height: 8),
                          Text('日常活动水平', style: theme.textTheme.bodyLarge),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              for (final ActivityLevel level
                                  in ActivityLevel.values)
                                ChoiceChip(
                                  label: Text(level.label),
                                  selected: _activityLevel == level,
                                  onSelected: (_) =>
                                      setState(() => _activityLevel = level),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '3. 食物过敏原（选填）',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '勾选后随机推荐会自动跳过相关食材。',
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
                                  selected: _allergens.contains(entry.key),
                                  onSelected: (bool sel) {
                                    setState(() {
                                      if (sel) {
                                        _allergens.add(entry.key);
                                      } else {
                                        _allergens.remove(entry.key);
                                      }
                                    });
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('onboarding_submit_button'),
                  onPressed: _submit,
                  child: const Text('开始随机健康食材'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
            Text(
              valueLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
