enum FitnessGoal {
  muscleGain('muscle_gain', '增肌', '适当重视优质蛋白、训练供能与均衡营养'),
  fatLoss('fat_loss', '减脂', '注重蛋白质、膳食纤维、饱腹感与合理能量密度'),
  maintenance('maintenance', '维持健康', '注重食物多样性、营养均衡与长期可持续');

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
  sedentary('sedentary', '久坐办公', '日常步数较少，以静坐为主', 1.20),
  light('light', '轻度活动', '日常有轻度步行或站立', 1.35),
  moderate('moderate', '中度活动', '日常活动规律，兼顾步行与家务', 1.50),
  active('active', '高强度活动', '体力劳动或每日高频运动', 1.68);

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
    this.fitnessGoal = FitnessGoal.maintenance,
    this.weeklyWorkouts = 3,
    this.activityLevel = ActivityLevel.moderate,
    this.mealsPerDay = 3,
    this.isSpecialPopulation = false,
    this.allergens = const <String>[],
    this.dislikedFoodIds = const <String>[],
    this.excludedFoodIds = const <String>[],
    this.hasCompletedOnboarding = false,
    this.themePreference = AppThemePreference.system,
  });

  final double weightKg;
  final double heightCm;
  final int age;
  final FitnessGoal fitnessGoal;
  final int weeklyWorkouts;
  final ActivityLevel activityLevel;
  final int mealsPerDay;
  final bool isSpecialPopulation;
  final List<String> allergens;
  final List<String> dislikedFoodIds;
  final List<String> excludedFoodIds;
  final bool hasCompletedOnboarding;
  final AppThemePreference themePreference;

  bool get requiresConservativeGuidance =>
      isSpecialPopulation || age < 18 || age > 65;

  UserProfile copyWith({
    double? weightKg,
    double? heightCm,
    int? age,
    FitnessGoal? fitnessGoal,
    int? weeklyWorkouts,
    ActivityLevel? activityLevel,
    int? mealsPerDay,
    bool? isSpecialPopulation,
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
      fitnessGoal: fitnessGoal ?? this.fitnessGoal,
      weeklyWorkouts: weeklyWorkouts ?? this.weeklyWorkouts,
      activityLevel: activityLevel ?? this.activityLevel,
      mealsPerDay: mealsPerDay ?? this.mealsPerDay,
      isSpecialPopulation: isSpecialPopulation ?? this.isSpecialPopulation,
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
      'fitnessGoal': fitnessGoal.code,
      'weeklyWorkouts': weeklyWorkouts,
      'activityLevel': activityLevel.code,
      'mealsPerDay': mealsPerDay,
      'isSpecialPopulation': isSpecialPopulation,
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
      fitnessGoal: FitnessGoal.fromCode(json['fitnessGoal'] as String?),
      weeklyWorkouts: (json['weeklyWorkouts'] as num? ?? 3).toInt(),
      activityLevel: ActivityLevel.fromCode(json['activityLevel'] as String?),
      mealsPerDay: (json['mealsPerDay'] as num? ?? 3).toInt(),
      isSpecialPopulation: json['isSpecialPopulation'] as bool? ?? false,
      allergens: List<String>.unmodifiable(
        (json['allergens'] as List<dynamic>? ?? const <dynamic>[]).cast<String>(),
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
