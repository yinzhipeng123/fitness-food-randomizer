class AppConstants {
  const AppConstants._();

  static const String appName = '今天吃点啥';
  static const String appSubtitle = '随机发现一种适合你的健康食材';
  static const String seedAssetPath = 'assets/data/foods_v1.json';
  static const String placeholderImagePath = 'assets/images/placeholder_food.webp';
  static const int maxRandomHistoryLength = 20;

  static const String standardNutritionDisclaimer =
      '说明：以上仅为单一健康食材的单次参考份量，不代表完整一餐，也不代表你当天的实际营养总摄入。'
      '估算结果仅供健康成年人日常饮食参考，不构成医学诊断或临床营养处方。';

  static const Map<String, String> allergenLabels = <String, String>{
    'egg': '鸡蛋',
    'dairy': '乳制品（牛奶/乳糖）',
    'fish': '鱼类',
    'shellfish': '甲壳与贝类海鲜',
    'soy': '大豆及豆制品',
    'tree_nut': '树坚果',
    'peanut': '花生',
    'gluten': '麸质谷物',
    'sesame': '芝麻',
  };

  static const Map<String, String> nutritionTagLabels = <String, String>{
    'high_protein': '高蛋白',
    'low_fat': '低脂',
    'complex_carb': '慢消化碳水',
    'high_fiber': '高膳食纤维',
    'high_satiety': '高饱腹感',
    'low_energy_density': '低能量密度',
    'omega_3': '富含 Omega-3',
    'healthy_fat': '优质脂肪',
    'antioxidant': '富含抗氧化物',
    'vitamin_c_rich': '富含维C',
    'mineral_rich': '富含矿物质',
    'iron_rich': '富含铁',
    'calcium_rich': '富含钙',
    'potassium_rich': '富含钾',
    'plant_protein': '植物蛋白',
    'muscle_friendly': '训练恢复友好',
    'fermented': '发酵乳品',
  };

  static const List<String> prohibitedHealthClaims = <String>[
    '直接增肌',
    '快速燃脂',
    '燃烧脂肪',
    '保证不掉肌肉',
    '治疗疾病',
    '包治',
    '替代正常训练',
    '替代训练',
    '瘦身神果',
    '刮油',
  ];

  static String allergenLabel(String code) => allergenLabels[code] ?? code;

  static String nutritionTagLabel(String tag) => nutritionTagLabels[tag] ?? tag;
}
