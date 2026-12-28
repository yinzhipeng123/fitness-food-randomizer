enum BiologicalSex {
  male('male', '男', 5.0, 1.00),
  female('female', '女', -161.0, 0.94),
  unspecified('unspecified', '暂未填写', -78.0, 0.97);

  const BiologicalSex(
    this.code,
    this.label,
    this.mifflinOffset,
    this.proteinLeanFactor,
  );

  final String code;
  final String label;

  /// Mifflin-St Jeor sex constant: +5 (male), -161 (female), -78 (neutral midpoint).
  final double mifflinOffset;

  /// Mild population-average lean-mass adjustment factor for g/kg protein reference.
  final double proteinLeanFactor;

  static BiologicalSex fromCode(String? code) {
    return BiologicalSex.values.firstWhere(
      (BiologicalSex s) => s.code == code,
      orElse: () => BiologicalSex.unspecified,
    );
  }
}

enum ConservativeModeReason {
  minorAge('minor_age', '未满 18 岁（未成年人）'),
  olderAdultAge('older_adult_age', '超过 65 岁（高龄人群）'),
  pregnantOrLactating('pregnant_or_lactating', '孕期或哺乳期'),
  medicalDietaryRestriction('medical_dietary_restriction', '慢性病或医嘱饮食需求'),
  manualSpecialPopulation('manual_special_population', '手动开启了特殊人群保守开关'),
  severeUnderweight('severe_underweight', '体重相对身高明显偏低（BMI < 17.5）'),
  severeObesity('severe_obesity', '体重基数明显偏高（BMI ≥ 32.0）');

  const ConservativeModeReason(this.code, this.label);

  final String code;
  final String label;
}

enum FitnessGoal {
  muscleGain('muscle_gain', '增肌', '适度热量盈余，优先保障优质蛋白与训练供能碳水'),
  fatLoss('fat_loss', '减脂', '温和热量缺口，重视高蛋白瘦体重保留、膳食纤维与饱腹感'),
  maintenance('maintenance', '维持健康', '能量收支平衡，注重营养均衡、食材多样性与长期可持续');

  const FitnessGoal(this.code, this.label, this.description);

  final String code;
  final String label;
  final String description;

  static FitnessGoal fromCode(String? code) {
    return FitnessGoal.values.firstWhere(
      (FitnessGoal g) => g.code == code,
      orElse: () => FitnessGoal.maintenance,
    );
  }
}

enum ActivityLevel {
  sedentary('sedentary', '久坐办公', '日常步数较少，以静坐办公为主', 1.20),
  light('light', '轻度活动', '日常有轻度步行、通勤或站立', 1.32),
  moderate('moderate', '中度活动', '日常活动规律，兼顾步行与日常体力消耗', 1.45),
  active('active', '高强度活动', '体力劳动较多或日常持续高活动量', 1.60);

  const ActivityLevel(this.code, this.label, this.description, this.factor);

  final String code;
  final String label;
  final String description;
  final double factor;

  static ActivityLevel fromCode(String? code) {
    return ActivityLevel.values.firstWhere(
      (ActivityLevel a) => a.code == code,
      orElse: () => ActivityLevel.moderate,
    );
  }
}

enum AppThemePreference {
  system('system', '跟随系统'),
  light('light', '浅色模式'),
  dark('dark', '深色模式');

  const AppThemePreference(this.code, this.label);

  final String code;
  final String label;

  static AppThemePreference fromCode(String? code) {
    return AppThemePreference.values.firstWhere(
      (AppThemePreference t) => t.code == code,
      orElse: () => AppThemePreference.system,
    );
  }
}

class UserProfile {
  const UserProfile({
    this.weightKg = 68.0,
    this.heightCm = 172.0,
    this.age = 28,
    this.sex = BiologicalSex.unspecified,
    this.fitnessGoal = FitnessGoal.maintenance,
    this.weeklyWorkouts = 3,
    this.activityLevel = ActivityLevel.moderate,
    this.mealsPerDay = 3,
    this.isSpecialPopulation = false,
    this.isPregnantOrLactating = false,
    this.hasMedicalDietaryRestriction = false,
    this.allergens = const <String>[],
    this.dislikedFoodIds = const <String>[],
    this.excludedFoodIds = const <String>[],
    this.hasCompletedOnboarding = false,
    this.themePreference = AppThemePreference.system,
  });

  static const int minStandardAdultAge = 18;
  static const int maxStandardAdultAge = 65;
  static const double severeUnderweightBmiThreshold = 17.5;
  static const double mildUnderweightBmiThreshold = 18.5;
  static const double adjustedWeightBmiThreshold = 30.0;
  static const double severeObesityBmiThreshold = 32.0;
  static const double severeLowWeightKgThreshold = 38.0;
  static const double severeHighWeightKgThreshold = 130.0;

  final double weightKg;
  final double heightCm;
  final int age;
  final BiologicalSex sex;
  final FitnessGoal fitnessGoal;
  final int weeklyWorkouts;
  final ActivityLevel activityLevel;
  final int mealsPerDay;

  /// Legacy coarse special-population switch retained for backward compatibility
  /// with persisted profiles created before T4.2-NUTRITION-01.
  final bool isSpecialPopulation;

  /// Explicit pregnancy or lactation protection flag.
  final bool isPregnantOrLactating;

  /// Explicit chronic disease / physician-supervised dietary restriction flag.
  final bool hasMedicalDietaryRestriction;

  final List<String> allergens;
  final List<String> dislikedFoodIds;
  final List<String> excludedFoodIds;
  final bool hasCompletedOnboarding;
  final AppThemePreference themePreference;

  /// Body Mass Index (kg/m^2) using sanitized height bounds to prevent division by zero.
  double get bmi {
    final double safeHeightM = (heightCm.isFinite && heightCm > 50.0
            ? heightCm
            : 172.0) /
        100.0;
    final double safeWeight =
        weightKg.isFinite && weightKg > 0 ? weightKg : 68.0;
    return safeWeight / (safeHeightM * safeHeightM);
  }

  /// Exact list of special-population / safety triggers active for this profile.
  /// Empty for a healthy 18–65 adult with BMI in [17.5, 32.0) and protection flags off.
  List<ConservativeModeReason> get conservativeModeReasons {
    final List<ConservativeModeReason> reasons = <ConservativeModeReason>[];
    if (age < minStandardAdultAge) {
      reasons.add(ConservativeModeReason.minorAge);
    } else if (age > maxStandardAdultAge) {
      reasons.add(ConservativeModeReason.olderAdultAge);
    }
    if (isPregnantOrLactating) {
      reasons.add(ConservativeModeReason.pregnantOrLactating);
    }
    if (hasMedicalDietaryRestriction) {
      reasons.add(ConservativeModeReason.medicalDietaryRestriction);
    }
    if (isSpecialPopulation &&
        !isPregnantOrLactating &&
        !hasMedicalDietaryRestriction) {
      reasons.add(ConservativeModeReason.manualSpecialPopulation);
    }
    final double currentBmi = bmi;
    if (currentBmi < severeUnderweightBmiThreshold ||
        weightKg < severeLowWeightKgThreshold) {
      reasons.add(ConservativeModeReason.severeUnderweight);
    } else if (currentBmi >= severeObesityBmiThreshold ||
        weightKg > severeHighWeightKgThreshold) {
      reasons.add(ConservativeModeReason.severeObesity);
    }
    return List<ConservativeModeReason>.unmodifiable(reasons);
  }

  /// True only when at least one concrete special-population / extreme-BMI trigger applies.
  bool get requiresConservativeGuidance => conservativeModeReasons.isNotEmpty;

  /// True when optional-at-migration required profile fields (e.g. sex) are not yet provided.
  bool get isMissingRequiredProfileInfo => missingProfileFields.isNotEmpty;

  List<String> get missingProfileFields {
    final List<String> missing = <String>[];
    if (sex == BiologicalSex.unspecified) {
      missing.add('性别');
    }
    return List<String>.unmodifiable(missing);
  }

  UserProfile copyWith({
    double? weightKg,
    double? heightCm,
    int? age,
    BiologicalSex? sex,
    FitnessGoal? fitnessGoal,
    int? weeklyWorkouts,
    ActivityLevel? activityLevel,
    int? mealsPerDay,
    bool? isSpecialPopulation,
    bool? isPregnantOrLactating,
    bool? hasMedicalDietaryRestriction,
    List<String>? allergens,
    List<String>? dislikedFoodIds,
    List<String>? excludedFoodIds,
    bool? hasCompletedOnboarding,
    AppThemePreference? themePreference,
  }) {
    return UserProfile(
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      age: age ?? this.age,
      sex: sex ?? this.sex,
      fitnessGoal: fitnessGoal ?? this.fitnessGoal,
      weeklyWorkouts: weeklyWorkouts ?? this.weeklyWorkouts,
      activityLevel: activityLevel ?? this.activityLevel,
      mealsPerDay: mealsPerDay ?? this.mealsPerDay,
      isSpecialPopulation: isSpecialPopulation ?? this.isSpecialPopulation,
      isPregnantOrLactating:
          isPregnantOrLactating ?? this.isPregnantOrLactating,
      hasMedicalDietaryRestriction:
          hasMedicalDietaryRestriction ?? this.hasMedicalDietaryRestriction,
      allergens: allergens != null
          ? List<String>.unmodifiable(allergens)
          : this.allergens,
      dislikedFoodIds: dislikedFoodIds != null
          ? List<String>.unmodifiable(dislikedFoodIds)
          : this.dislikedFoodIds,
      excludedFoodIds: excludedFoodIds != null
          ? List<String>.unmodifiable(excludedFoodIds)
          : this.excludedFoodIds,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      themePreference: themePreference ?? this.themePreference,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'weightKg': weightKg,
      'heightCm': heightCm,
      'age': age,
      'sex': sex.code,
      'fitnessGoal': fitnessGoal.code,
      'weeklyWorkouts': weeklyWorkouts,
      'activityLevel': activityLevel.code,
      'mealsPerDay': mealsPerDay,
      'isSpecialPopulation': isSpecialPopulation,
      'isPregnantOrLactating': isPregnantOrLactating,
      'hasMedicalDietaryRestriction': hasMedicalDietaryRestriction,
      'allergens': allergens,
      'dislikedFoodIds': dislikedFoodIds,
      'excludedFoodIds': excludedFoodIds,
      'hasCompletedOnboarding': hasCompletedOnboarding,
      'themePreference': themePreference.code,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      weightKg: (json['weightKg'] as num? ?? 68.0).toDouble(),
      heightCm: (json['heightCm'] as num? ?? 172.0).toDouble(),
      age: (json['age'] as num? ?? 28).toInt(),
      sex: BiologicalSex.fromCode(json['sex'] as String?),
      fitnessGoal: FitnessGoal.fromCode(json['fitnessGoal'] as String?),
      weeklyWorkouts: (json['weeklyWorkouts'] as num? ?? 3).toInt(),
      activityLevel: ActivityLevel.fromCode(json['activityLevel'] as String?),
      mealsPerDay: (json['mealsPerDay'] as num? ?? 3).toInt(),
      isSpecialPopulation: json['isSpecialPopulation'] as bool? ?? false,
      isPregnantOrLactating: json['isPregnantOrLactating'] as bool? ?? false,
      hasMedicalDietaryRestriction:
          json['hasMedicalDietaryRestriction'] as bool? ?? false,
      allergens: List<String>.unmodifiable(
        (json['allergens'] as List<dynamic>? ?? const <dynamic>[])
            .cast<String>(),
      ),
      dislikedFoodIds: List<String>.unmodifiable(
        (json['dislikedFoodIds'] as List<dynamic>? ?? const <dynamic>[])
            .cast<String>(),
      ),
      excludedFoodIds: List<String>.unmodifiable(
        (json['excludedFoodIds'] as List<dynamic>? ?? const <dynamic>[])
            .cast<String>(),
      ),
      hasCompletedOnboarding: json['hasCompletedOnboarding'] as bool? ?? false,
      themePreference: AppThemePreference.fromCode(
        json['themePreference'] as String?,
      ),
    );
  }
}
