import '../../core/utils/number_formatters.dart';
import '../entities/daily_nutrition_targets.dart';
import '../entities/food.dart';
import '../entities/food_nutrition_state.dart';
import '../entities/nutrition_portion_result.dart';
import '../entities/user_profile.dart';

/// Generates scientifically grounded, goal-specific nutrition guidance from a
/// food's verified nutrients, micronutrients, and the user's live calculated
/// daily targets and recommended single-serving amount.
///
/// Strictly avoids pseudoscience or superficial keyword swapping: each goal
/// uses a distinct nutritional lens (surplus & recovery vs. deficit, lean-mass
/// retention & satiety vs. energy balance & dietary diversity) backed by the
/// actual computed numbers for the selected state.
class FoodGuidanceGenerator {
  const FoodGuidanceGenerator();

  PersonalizedFoodGuidance generate({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets dailyTargets,
    required double recommendedGrams,
    required NutritionAmount estimatedNutrients,
    required bool isHighFatProtein,
    required bool isAvocadoLikeFruit,
    required bool isOilLikeOther,
  }) {
    final String gramsText =
        '约 ${NumberFormatters.formatGrams(recommendedGrams)}（${state.weightBasisLabel}）';
    final String nutrientSnapshot = _formatServingMacroSnapshot(
      estimatedNutrients,
    );
    final String microHighlight = _formatMicroHighlight(food);

    if (dailyTargets.isConservativeMode) {
      return _buildConservativeGuidance(
        food: food,
        gramsText: gramsText,
        nutrientSnapshot: nutrientSnapshot,
        microHighlight: microHighlight,
        dailyTargets: dailyTargets,
      );
    }

    final String oneLine = _buildOneLineSummary(
      food: food,
      state: state,
      dailyTargets: dailyTargets,
      estimatedNutrients: estimatedNutrients,
      isHighFatProtein: isHighFatProtein,
      isAvocadoLikeFruit: isAvocadoLikeFruit,
      isOilLikeOther: isOilLikeOther,
    );

    final String why = _buildWhyRecommended(
      food: food,
      state: state,
      dailyTargets: dailyTargets,
      gramsText: gramsText,
      nutrientSnapshot: nutrientSnapshot,
      estimatedNutrients: estimatedNutrients,
      isHighFatProtein: isHighFatProtein,
      isAvocadoLikeFruit: isAvocadoLikeFruit,
      isOilLikeOther: isOilLikeOther,
    );

    final String body = _buildBodyBenefits(
      food: food,
      dailyTargets: dailyTargets,
      microHighlight: microHighlight,
      estimatedNutrients: estimatedNutrients,
    );

    final String fitness = _buildGoalFitnessValue(
      food: food,
      state: state,
      dailyTargets: dailyTargets,
      gramsText: gramsText,
      estimatedNutrients: estimatedNutrients,
      isHighFatProtein: isHighFatProtein,
      isAvocadoLikeFruit: isAvocadoLikeFruit,
      isOilLikeOther: isOilLikeOther,
    );

    return PersonalizedFoodGuidance(
      oneLineSummary: oneLine,
      whyRecommended: why,
      bodyBenefits: body,
      goalFitnessValue: fitness,
    );
  }

  PersonalizedFoodGuidance _buildConservativeGuidance({
    required Food food,
    required String gramsText,
    required String nutrientSnapshot,
    required String microHighlight,
    required DailyNutritionTargets dailyTargets,
  }) {
    final String reasonLabels = dailyTargets.conservativeReasons
        .map((ConservativeModeReason r) => r.label)
        .join('、');

    final String oneLine =
        '温和参考：${food.nameZh}可提供$microHighlight，当前按保守均衡口径推荐。';
    final String why =
        '${food.whyRecommended}\n\n'
        '结合你当前的保守参考状态（$reasonLabels），本食材单次温和份量$gramsText'
        '${nutrientSnapshot.isNotEmpty ? '（约含$nutrientSnapshot）' : ''}，'
        '侧重日常营养补充与消化耐受，不套用高强度健身增肌或激进减脂系数。';
    final String body =
        '${food.bodyBenefits}'
        '${microHighlight.isNotEmpty ? ' 其所含的$microHighlight有助于日常膳食结构均衡。' : ''}';
    final String fitness =
        '当前已启用温和保守参考模式（触发原因：$reasonLabels），不建议围绕单一目标大幅拉高热量盈余或制造明显热量缺口。'
        '建议将${food.nameZh}作为多样化日常饮食的一部分，具体摄入上限与特殊时期营养方案请遵从医生或注册营养师指导。';

    return PersonalizedFoodGuidance(
      oneLineSummary: oneLine,
      whyRecommended: why,
      bodyBenefits: body,
      goalFitnessValue: fitness,
    );
  }

  String _buildOneLineSummary({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets dailyTargets,
    required NutritionAmount estimatedNutrients,
    required bool isHighFatProtein,
    required bool isAvocadoLikeFruit,
    required bool isOilLikeOther,
  }) {
    final double? kcal = estimatedNutrients.energyKcal;
    final double? protein = estimatedNutrients.proteinG;
    final double? carbs = estimatedNutrients.carbsG;
    final double? fat = estimatedNutrients.fatG;
    final double? fiber = estimatedNutrients.fiberG;

    switch (dailyTargets.goal) {
      case FitnessGoal.muscleGain:
        if (food.portionGroup == PortionGroup.highProtein && protein != null) {
          return isHighFatProtein
              ? '增肌优选：单次约供 ${protein.toStringAsFixed(1)} g 优质蛋白与健康脂肪，兼顾训练恢复与热量盈余。'
              : '增肌优选：单次约供 ${protein.toStringAsFixed(1)} g 高效完全蛋白，轻松推进全天蛋白目标。';
        }
        if (food.portionGroup == PortionGroup.staple && carbs != null) {
          return '增肌供能：单次约提供 ${carbs.toStringAsFixed(1)} g 复合碳水，支持训练糖原储备与体力恢复。';
        }
        if (food.portionGroup == PortionGroup.vegetable) {
          return '增肌搭档：补充微量营养素与适度膳食纤维，助力高蛋白饮食消化且不挤占正餐热量。';
        }
        if (food.portionGroup == PortionGroup.fruit) {
          if (isAvocadoLikeFruit && fat != null) {
            return '增肌能量脂：单次约含 ${fat.toStringAsFixed(1)} g 植物不饱和脂肪，帮助温和补足盈余热量。';
          }
          return carbs != null
              ? '增肌加餐：提供约 ${carbs.toStringAsFixed(1)} g 天然果糖与维生素，适合训练前后轻盈补能。'
              : food.oneLineBenefit;
        }
        if ((food.portionGroup == PortionGroup.nutSeed || isOilLikeOther) &&
            fat != null) {
          return '增肌优质脂：单次约含 ${fat.toStringAsFixed(1)} g 不饱和脂肪，高能量密度更易达标盈余。';
        }
        if (food.portionGroup == PortionGroup.legume && protein != null) {
          return '增肌植物蛋白：单次约含 ${protein.toStringAsFixed(1)} g 植物蛋白与复合碳水，丰富全天蛋白来源。';
        }
        if (food.portionGroup == PortionGroup.dairy && protein != null) {
          return '增肌乳品：单次约供 ${protein.toStringAsFixed(1)} g 易吸收乳蛋白与钙质，方便加餐补给。';
        }
        return '增肌参考：${food.oneLineBenefit}';

      case FitnessGoal.fatLoss:
        if (food.portionGroup == PortionGroup.highProtein &&
            protein != null &&
            kcal != null) {
          return isHighFatProtein
              ? '减脂控份：保留优质蛋白（${protein.toStringAsFixed(1)} g）与健康脂肪，按单餐脂肪预算精准控量。'
              : '减脂高蛋白：仅约 ${kcal.round()} kcal 即可获得 ${protein.toStringAsFixed(1)} g 蛋白，助维持瘦体重与饱腹感。';
        }
        if (food.portionGroup == PortionGroup.staple &&
            carbs != null &&
            kcal != null) {
          return fiber != null && fiber >= 2.0
              ? '减脂控碳主食：约 ${kcal.round()} kcal、含 ${fiber.toStringAsFixed(1)} g 纤维，稳态供能不挨饿。'
              : '减脂定量主食：单次约 ${carbs.toStringAsFixed(1)} g 碳水，保住基础训练体能且不破热量缺口。';
        }
        if (food.portionGroup == PortionGroup.vegetable && kcal != null) {
          return '减脂饱腹主力：单次仅约 ${kcal.round()} kcal 却体积充足，提升餐后满足感与纤维摄入。';
        }
        if (food.portionGroup == PortionGroup.fruit && kcal != null) {
          return isAvocadoLikeFruit
              ? '减脂定量好脂：按脂肪预算控量，兼顾饱腹感与脂溶性维生素吸收。'
              : '减脂清甜加餐：单次约 ${kcal.round()} kcal，以天然整果替代高糖零食更易控热量。';
        }
        if ((food.portionGroup == PortionGroup.nutSeed || isOilLikeOther) &&
            kcal != null) {
          return '减脂定量油脂：严控在约 ${kcal.round()} kcal，既保障必需脂肪酸又避免热量超标。';
        }
        if (food.portionGroup == PortionGroup.legume && kcal != null) {
          return '减脂高纤豆类：约 ${kcal.round()} kcal 兼顾植物蛋白与饱腹纤维，适合替代部分精制主食。';
        }
        if (food.portionGroup == PortionGroup.dairy &&
            protein != null &&
            kcal != null) {
          return '减脂乳品参考：约 ${kcal.round()} kcal 提供 ${protein.toStringAsFixed(1)} g 蛋白与钙质，轻盈抗饿。';
        }
        return '减脂参考：${food.oneLineBenefit}';

      case FitnessGoal.maintenance:
        if (kcal != null && protein != null && protein >= 8.0) {
          return '均衡膳食：单次约 ${kcal.round()} kcal、含 ${protein.toStringAsFixed(1)} g 蛋白，适合日常食材多样轮换。';
        }
        if (kcal != null && fiber != null && fiber >= 2.5) {
          return '均衡高纤：单次约 ${kcal.round()} kcal、含 ${fiber.toStringAsFixed(1)} g 膳食纤维，助力日常饮食平衡。';
        }
        return '均衡日常：${food.oneLineBenefit}';
    }
  }

  String _buildWhyRecommended({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets dailyTargets,
    required String gramsText,
    required String nutrientSnapshot,
    required NutritionAmount estimatedNutrients,
    required bool isHighFatProtein,
    required bool isAvocadoLikeFruit,
    required bool isOilLikeOther,
  }) {
    final double? kcal100 = state.energyKcal;
    final double? p100 = state.proteinG;
    final double? f100 = state.fatG;
    final double? fib100 = state.fiberG;
    final double? kcalServ = estimatedNutrients.energyKcal;
    final double? pServ = estimatedNutrients.proteinG;
    final double? cServ = estimatedNutrients.carbsG;
    final double? fServ = estimatedNutrients.fatG;

    final StringBuffer extra = StringBuffer();
    switch (dailyTargets.goal) {
      case FitnessGoal.muscleGain:
        if (food.portionGroup == PortionGroup.highProtein && pServ != null) {
          final int pPct = _sharePercent(pServ, dailyTargets.proteinGrams);
          extra.write(
            isHighFatProtein
                ? '在增肌期（全天参考能量约 ${dailyTargets.targetEnergyKcal.round()} kcal），$gramsText 不仅能提供约 ${pServ.toStringAsFixed(1)} g 优质蛋白（占全天目标约 $pPct%），其天然脂肪也帮助更温和地达成热量盈余，无需靠油炸或精制糖凑热量。'
                : '在增肌期（全天蛋白参考约 ${dailyTargets.proteinGrams.round()} g），$gramsText 即可贡献约 ${pServ.toStringAsFixed(1)} g 完全蛋白（约占全天目标 $pPct%），且脂肪负担低，能把更多热量预算留给训练所需的复合碳水。',
          );
        } else if (food.portionGroup == PortionGroup.staple && cServ != null) {
          final int cPct = _sharePercent(cServ, dailyTargets.carbsGrams);
          extra.write(
            '增肌阶段每日碳水参考约 ${dailyTargets.carbsGrams.round()} g；$gramsText 可稳定提供约 ${cServ.toStringAsFixed(1)} g 碳水（约占全天 $cPct%），为力量训练与肌糖原补充打下扎实能量基础。',
          );
        } else if (food.portionGroup == PortionGroup.vegetable) {
          extra.write(
            '增肌期往往蛋白质与主食摄入量偏高，$gramsText 既补充日常所需的维生素、矿物质和膳食纤维以支持肠道运转，又不会因体积过大而导致正餐吃不下足够热量。',
          );
        } else if (food.portionGroup == PortionGroup.nutSeed ||
            isAvocadoLikeFruit ||
            isOilLikeOther) {
          extra.write(
            '增肌期全天脂肪预算约 ${dailyTargets.fatGrams.round()} g；$gramsText 能量密度较高且以天然植物不饱和脂肪为主${fServ != null ? '（约含脂肪 ${fServ.toStringAsFixed(1)} g）' : ''}，适合在食欲有限时帮助平稳补齐热量盈余。',
          );
        } else {
          extra.write(
            '结合增肌期约 ${dailyTargets.targetEnergyKcal.round()} kcal 的每日能量需求，本次推荐 $gramsText'
            '${nutrientSnapshot.isNotEmpty ? '（约含$nutrientSnapshot）' : ''}，可在保障优质宏量营养的同时提升全天微营养素覆盖率。',
          );
        }

      case FitnessGoal.fatLoss:
        if (food.portionGroup == PortionGroup.highProtein &&
            pServ != null &&
            kcalServ != null) {
          final double? proteinPer100Kcal =
              (p100 != null && kcal100 != null && kcal100 > 0)
              ? (p100 / kcal100) * 100.0
              : null;
          if (isHighFatProtein) {
            extra.write(
              '减脂期全天脂肪预算相对收紧（约 ${dailyTargets.fatGrams.round()} g）。该食材每 100 g 含脂肪约 ${f100?.toStringAsFixed(1) ?? '较高'} g，因此引擎已自动将其单次量控制在 $gramsText（约 ${kcalServ.round()} kcal、蛋白 ${pServ.toStringAsFixed(1)} g），让你既获得优质蛋白与好脂肪，又不突破单餐热量与脂肪预算。',
            );
          } else {
            extra.write(
              '减脂期最看重「单位热量的蛋白质效率」：每 100 kcal 该食材约可提供 ${proteinPer100Kcal?.toStringAsFixed(1) ?? '较高'} g 蛋白质。本次 $gramsText 仅约 ${kcalServ.round()} kcal，就能贡献 ${pServ.toStringAsFixed(1)} g 蛋白，在温和热量缺口下帮助维持瘦体重并延长饱腹时间。',
            );
          }
        } else if (food.portionGroup == PortionGroup.vegetable &&
            kcal100 != null) {
          extra.write(
            '每 100 g（${state.weightBasisLabel}）仅约 ${kcal100.round()} kcal，属于典型的低能量密度高体积食材。减脂期推荐份量偏向区间中上限（$gramsText），用充足餐盘体积和膳食纤维缓解热量缺口带来的饥饿感。',
          );
        } else if (food.portionGroup == PortionGroup.staple &&
            cServ != null &&
            kcalServ != null) {
          extra.write(
            '减脂无需极端断碳：全天仍保留约 ${dailyTargets.carbsGrams.round()} g 碳水以维持训练表现与日常精力。将本主食精准定量在 $gramsText（约 ${kcalServ.round()} kcal、碳水 ${cServ.toStringAsFixed(1)} g），既能平稳供能，又不易无意吃超热量。',
          );
        } else if (food.portionGroup == PortionGroup.nutSeed ||
            isAvocadoLikeFruit ||
            isOilLikeOther) {
          extra.write(
            '减脂期同样需要保证基础脂肪摄入（全天参考约 ${dailyTargets.fatGrams.round()} g）以维持激素平衡和脂溶性维生素吸收；但此类食材热量密度极高，引擎已按单餐脂肪预算收紧至 $gramsText'
            '${kcalServ != null ? '（约 ${kcalServ.round()} kcal）' : ''}，做到「补好脂不超标」。',
          );
        } else {
          extra.write(
            '在减脂期全天约 ${dailyTargets.targetEnergyKcal.round()} kcal 预算下，$gramsText'
            '${nutrientSnapshot.isNotEmpty ? '（约含$nutrientSnapshot）' : ''}'
            '${fib100 != null && fib100 >= 3.0 ? '，同时具备较好的膳食纤维密度，有助于增强饱腹感' : ''}，更容易长期稳定执行。',
          );
        }

      case FitnessGoal.maintenance:
        extra.write(
          '在维持健康（能量平衡约 ${dailyTargets.targetEnergyKcal.round()} kcal）模式下，饮食核心是食材多样化与长期可执行。本次推荐 $gramsText'
          '${nutrientSnapshot.isNotEmpty ? '（约含$nutrientSnapshot）' : ''}，适合与不同品类的天然单食材交替搭配，避免饮食结构单一。',
        );
    }

    return '${food.whyRecommended}\n\n${extra.toString()}';
  }

  String _buildBodyBenefits({
    required Food food,
    required DailyNutritionTargets dailyTargets,
    required String microHighlight,
    required NutritionAmount estimatedNutrients,
  }) {
    final StringBuffer tail = StringBuffer();
    if (microHighlight.isNotEmpty) {
      tail.write('按当前建议份量食用时，除基础宏量营养外，还能顺带补充$microHighlight');
      if (estimatedNutrients.fiberG != null &&
          estimatedNutrients.fiberG! >= 2.0) {
        tail.write(
          '与约 ${estimatedNutrients.fiberG!.toStringAsFixed(1)} g 膳食纤维',
        );
      }
      tail.write('。');
    }

    switch (dailyTargets.goal) {
      case FitnessGoal.muscleGain:
        tail.write('在较高训练负荷（每周 ${dailyTargets.weeklyWorkouts} 次）下，充足的微营养素与水分电解质有助于维持正常的能量代谢、神经肌肉功能与日常恢复节律。');
      case FitnessGoal.fatLoss:
        tail.write('热量控制阶段若饮食过于单一，容易出现维生素或矿物质摄入不足；优先选择天然未深加工的单一食材，能在控卡的同时守住日常营养密度与精力状态。');
      case FitnessGoal.maintenance:
        tail.write('将此类天然食材规律纳入每周餐桌轮换，有助于在能量平稳的前提下维持肠道、心血管与日常代谢的长期健康基础。');
    }

    return '${food.bodyBenefits}\n\n${tail.toString()}';
  }

  String _buildGoalFitnessValue({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets dailyTargets,
    required String gramsText,
    required NutritionAmount estimatedNutrients,
    required bool isHighFatProtein,
    required bool isAvocadoLikeFruit,
    required bool isOilLikeOther,
  }) {
    final double? kcal = estimatedNutrients.energyKcal;
    final double? p = estimatedNutrients.proteinG;
    final double? f = estimatedNutrients.fatG;
    final double? c = estimatedNutrients.carbsG;
    final double? fib = estimatedNutrients.fiberG;

    final int ePct = kcal != null
        ? _sharePercent(kcal, dailyTargets.targetEnergyKcal)
        : 0;
    final int pPct = p != null ? _sharePercent(p, dailyTargets.proteinGrams) : 0;
    final int cPct = c != null ? _sharePercent(c, dailyTargets.carbsGrams) : 0;
    final int fPct = f != null ? _sharePercent(f, dailyTargets.fatGrams) : 0;

    switch (dailyTargets.goal) {
      case FitnessGoal.muscleGain:
        final String surplusText =
            '+${dailyTargets.energyAdjustmentKcal.round()} kcal';
        if (food.portionGroup == PortionGroup.highProtein) {
          return '【增肌定位：核心蛋白构建】你当前的增肌目标为每日约 ${dailyTargets.targetEnergyKcal.round()} kcal（温和盈余 $surplusText）、蛋白质约 ${dailyTargets.proteinGrams.round()} g（按每日 ${dailyTargets.mealsPerDay} 餐分配）。'
              '单次食用 $gramsText ${food.nameZh}可提供约 ${p?.toStringAsFixed(1) ?? '—'} g 蛋白（约占全天 $pPct%）、能量约 ${kcal?.round() ?? 0} kcal（约占全天 $ePct%）。'
              '${isHighFatProtein ? '因其同时带有较高脂肪，适合安排在非训前正餐，帮助平稳拉足盈余热量；' : '因其脂肪较低、消化负担小，很适合搭配高碳水主食用于训练后正餐恢复；'}'
              '单一食材无法独立决定增肌效果，需结合循序渐进的抗阻训练、睡眠与全天蛋白达标。';
        }
        if (food.portionGroup == PortionGroup.staple) {
          return '【增肌定位：训练糖原燃料】当前增肌全天碳水参考约 ${dailyTargets.carbsGrams.round()} g，以支持每周 ${dailyTargets.weeklyWorkouts} 次训练的糖原消耗。'
              '$gramsText ${food.nameZh}约提供 ${c?.toStringAsFixed(1) ?? '—'} g 碳水（约占全天 $cPct%）与 ${kcal?.round() ?? 0} kcal 能量（约占全天 $ePct%），适合放在力量训练前 1.5–2 小时或训练后正餐，与优质蛋白食材搭配使用。';
        }
        if (food.portionGroup == PortionGroup.vegetable) {
          return '【增肌定位：微量营养与消化护航】增肌期重点在于稳定吃够热量与蛋白，因此本蔬菜推荐保持在适中的 $gramsText（仅占全天能量约 $ePct%），既补充关键维矿物质与适度膳食纤维，又避免过度饱胀影响主食与蛋白的摄入完成度。';
        }
        if (food.portionGroup == PortionGroup.fruit) {
          return isAvocadoLikeFruit
              ? '【增肌定位：浓缩植物好脂】$gramsText ${food.nameZh}约提供 ${f?.toStringAsFixed(1) ?? '—'} g 脂肪（约占全天脂肪目标 $fPct%）与 ${kcal?.round() ?? 0} kcal 能量，适合在不增加肠胃体积负担的情况下温和补齐增肌热量盈余。'
              : '【增肌定位：训练前后轻盈补碳】$gramsText ${food.nameZh}约提供 ${c?.toStringAsFixed(1) ?? '—'} g 天然碳水（约占全天 $cPct%）与抗氧化成分，适合作为训前轻量补能或两餐间加餐，不替代正餐主食。';
        }
        if (food.portionGroup == PortionGroup.nutSeed || isOilLikeOther) {
          return '【增肌定位：高效必需脂肪与热量补充】增肌期全天脂肪参考约 ${dailyTargets.fatGrams.round()} g。$gramsText ${food.nameZh}约提供 ${f?.toStringAsFixed(1) ?? '—'} g 脂肪（约占全天 $fPct%）与 ${kcal?.round() ?? 0} kcal 能量，少量即可辅助达标盈余，同时避开反式脂肪与深加工零食。';
        }
        return '【增肌定位：多样化蛋白/能量拼图】在全天约 ${dailyTargets.targetEnergyKcal.round()} kcal、蛋白 ${dailyTargets.proteinGrams.round()} g 的增肌框架下，$gramsText ${food.nameZh}约贡献 ${kcal?.round() ?? 0} kcal（$ePct%）'
            '${p != null && p >= 3.0 ? '及 ${p.toStringAsFixed(1)} g 蛋白（$pPct%）' : ''}，适合作为日常正餐或训练日加餐的灵活补充。';

      case FitnessGoal.fatLoss:
        final String deficitNote = dailyTargets.hasLowBmiDeficitProtection
            ? '因当前 BMI 偏轻已自动保护为能量平衡，不制造明显缺口'
            : '温和热量缺口约 ${(-dailyTargets.energyAdjustmentKcal).round()} kcal';
        if (food.portionGroup == PortionGroup.highProtein) {
          return '【减脂定位：优先守住瘦体重与饱腹感】你当前的减脂参考为每日约 ${dailyTargets.targetEnergyKcal.round()} kcal（$deficitNote），全天蛋白参考上调至约 ${dailyTargets.proteinGrams.round()} g 以支持减脂期肌肉维持。'
              '$gramsText ${food.nameZh}可贡献约 ${p?.toStringAsFixed(1) ?? '—'} g 蛋白（约占全天 $pPct%），占用能量约 ${kcal?.round() ?? 0} kcal（约占全天 $ePct%）。'
              '${isHighFatProtein ? '由于其自身含脂肪约 ${f?.toStringAsFixed(1) ?? '—'} g（约占全天脂肪预算 $fPct%），烹调建议清蒸、水煮或空气炸锅少油处理，避免额外用油叠加热量。' : '低脂高蛋白特性让你在有限热量预算中更有余地保留适量主食与健康脂肪，降低节食疲劳。'}';
        }
        if (food.portionGroup == PortionGroup.staple) {
          return '【减脂定位：定量稳态碳水，拒绝极端断碳】当前减脂方案仍保留约 ${dailyTargets.carbsGrams.round()} g/天碳水以维系训练质量与日常专注度。'
              '$gramsText ${food.nameZh}约占全天碳水 $cPct%（${c?.toStringAsFixed(1) ?? '—'} g）、能量 $ePct%（${kcal?.round() ?? 0} kcal）'
              '${fib != null && fib >= 1.5 ? '，并带来约 ${fib.toStringAsFixed(1)} g 膳食纤维' : ''}；建议优先安排在训练前后或白天正餐，与高蛋白及足量蔬菜同吃以减缓餐后血糖波动。';
        }
        if (food.portionGroup == PortionGroup.vegetable) {
          return '【减脂定位：高体积低热量饱腹基石】在减脂全天约 ${dailyTargets.targetEnergyKcal.round()} kcal 预算中，$gramsText ${food.nameZh}仅占约 $ePct% 热量（${kcal?.round() ?? 0} kcal）'
              '${fib != null ? '，却能带来约 ${fib.toStringAsFixed(1)} g 膳食纤维' : ''}和充足咀嚼满足感，是减少热量缺口期饥饿感的实用帮手；注意少油焯水/清炒，别让大量烹调油抵消低热量优势。';
        }
        if (food.portionGroup == PortionGroup.fruit) {
          return isAvocadoLikeFruit
              ? '【减脂定位：定量优质脂肪来源】$gramsText ${food.nameZh}约含脂肪 ${f?.toStringAsFixed(1) ?? '—'} g（占全天脂肪目标约 $fPct%）与 ${kcal?.round() ?? 0} kcal，适合用来替代沙拉酱或黄油，但不宜当作低卡水果大份畅吃。'
              : '【减脂定位：控量天然果甜加餐】$gramsText ${food.nameZh}约占全天能量 $ePct%（${kcal?.round() ?? 0} kcal）、碳水 $cPct%（${c?.toStringAsFixed(1) ?? '—'} g），适合整果咀嚼替代含糖饮品或糕点，不建议榨汁过滤膳食纤维。';
        }
        if (food.portionGroup == PortionGroup.nutSeed || isOilLikeOther) {
          return '【减脂定位：守住基础脂肪底线而不超卡】减脂期全天脂肪参考约 ${dailyTargets.fatGrams.round()} g（避免过低脂肪影响内分泌健康）。$gramsText ${food.nameZh}约占全天脂肪 $fPct%（${f?.toStringAsFixed(1) ?? '—'} g）、热量 $ePct%（${kcal?.round() ?? 0} kcal），建议称量或按把/勺取用，防止随手抓食导致热量隐性超标。';
        }
        return '【减脂定位：高营养密度控卡拼图】在全天约 ${dailyTargets.targetEnergyKcal.round()} kcal 的减脂框架下，$gramsText ${food.nameZh}约占全天能量 $ePct%（${kcal?.round() ?? 0} kcal）'
            '${p != null && p >= 3.0 ? '、贡献 ${p.toStringAsFixed(1)} g 蛋白（$pPct%）' : ''}'
            '${fib != null && fib >= 2.0 ? '与 ${fib.toStringAsFixed(1)} g 纤维' : ''}，适合搭配少油烹调与规律力量训练长期坚持。';

      case FitnessGoal.maintenance:
        return '【维持健康定位：能量平衡与长期多样化】你当前的能量平衡参考约为每日 ${dailyTargets.targetEnergyKcal.round()} kcal（蛋白 ${dailyTargets.proteinGrams.round()} g / 脂肪 ${dailyTargets.fatGrams.round()} g / 碳水 ${dailyTargets.carbsGrams.round()} g）。'
            '$gramsText ${food.nameZh}约占全天能量 $ePct%（${kcal?.round() ?? 0} kcal）'
            '${p != null && p >= 4.0 ? '、提供约 ${p.toStringAsFixed(1)} g 蛋白（占全天 $pPct%）' : ''}'
            '${c != null && c >= 8.0 ? '、碳水约 ${c.toStringAsFixed(1)} g（占全天 $cPct%）' : ''}'
            '${f != null && f >= 5.0 ? '、脂肪约 ${f.toStringAsFixed(1)} g（占全天 $fPct%）' : ''}。'
            '维持期无需执着于单一营养素极致化，建议与不同品类天然食材规律轮换，配合每周 ${dailyTargets.weeklyWorkouts} 次运动维持长期体能与代谢稳定。';
    }
  }

  String _formatServingMacroSnapshot(NutritionAmount amount) {
    final List<String> parts = <String>[];
    if (amount.energyKcal != null) {
      parts.add('${amount.energyKcal!.round()} kcal');
    }
    if (amount.proteinG != null && amount.proteinG! >= 0.5) {
      parts.add('蛋白 ${amount.proteinG!.toStringAsFixed(1)} g');
    }
    if (amount.fatG != null && amount.fatG! >= 0.5) {
      parts.add('脂肪 ${amount.fatG!.toStringAsFixed(1)} g');
    }
    if (amount.carbsG != null && amount.carbsG! >= 0.5) {
      parts.add('碳水 ${amount.carbsG!.toStringAsFixed(1)} g');
    }
    return parts.join('、');
  }

  String _formatMicroHighlight(Food food) {
    final List<String> items = <String>[
      ...food.keyVitamins.take(2),
      ...food.keyMinerals.take(2),
      ...food.featuredNutrients.take(1),
    ];
    if (items.isEmpty) return '多种天然微量营养素';
    return items.take(3).join('、');
  }

  int _sharePercent(double part, double total) {
    if (!part.isFinite || !total.isFinite || total <= 0 || part <= 0) {
      return 0;
    }
    return ((part / total) * 100.0).round().clamp(1, 100);
  }
}
