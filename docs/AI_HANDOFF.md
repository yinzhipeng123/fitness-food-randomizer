# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2026-12-28
- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（**今后所有 AI Agent、Git、Flutter 与 Codemagic 操作均必须以此英文目录为准**）
- **当前阶段**：Phase 1–3、`T3.5-SIGN-01`、`527c915`、`T3.6-IAP-01`（`9a89074`）、`T4.1-FOOD-01`（`0fc1ce1`）、`T4.1-FOOD-02`（`251eed8`，100 种 USDA 核验食材 + 100/100 实拍 WebP，已推送 `origin/main`）均已完成；**本次已完成任务 `T4.2-NUTRITION-01`（全项目营养计算逻辑审计与目标驱动统一重构 + 精确特殊人群保护修复 + 100 种食材动态份量与差异化文案 + 47/47 自动化测试全部通过）**，即将完成本地提交并普通推送至 `origin/main`（不触发 Codemagic 编译）。

---

## 1. 环境与关键配置快照

| 配置项 | 当前值 | 备注 |
|---|---|---|
| 唯一本地开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | 纯英文路径，旧中文目录已删除 |
| 本地 Flutter / Dart SDK | Flutter `3.47.9` (stable) / Dart `3.13.7` | SDK 位于 `D:\tools\flutter\bin` |
| Codemagic 环境与签名 | `mac_mini_m2`、`flutter: 3.47.9`、`xcode: latest`、证书 `"测试证书"`、描述文件 `fitness_food_adhoc_profile` | `codemagic.yaml` 保持零改动，未触发云端构建 |
| Git 分支与 Remote | 当前分支 `main`（追踪 `origin/main`）；`origin` → `https://github.com/yinzhipeng123/fitness-food-randomizer.git` | 本次按任务要求验证通过后普通推送 `origin/main` 并核对 SHA |
| App Display Name / Bundle ID | `今天吃点啥` / `com.yinzhipeng.fitnessfood`（iOS Deployment Target `15.0`） | 保持不变 |
| 当前活跃食材库与实拍图 | **100 种** USDA 官方核验单食材（`3.0.0-batch100`）/ 500 总规划（余 400 种 `pending_verification` 未导入）；真实实拍 WebP **100 / 100（100.0%）** | 离线食材总资产约 `3.14 MB` |
| 营养计算引擎（`T4.2-NUTRITION-01`） | 纯 Dart 统一引擎：`DailyNutritionTargets` + 100 种食材单餐预算动态份量 + `FoodGuidanceGenerator` + 精确 `ConservativeModeReason` 保护 | 完整公式与文献记录见 `docs/NUTRITION_RULES.md` 与 `ADR-014` |

---

## 2. 本次任务完成记录：`T4.2-NUTRITION-01`（2026-12-28）

### 2.1 第一阶段审计定位的核心根因
1. **缺少生理性别输入**：原 `UserProfile` 无性别字段，BMR 静默写死中性常量 `-78` 且未提示用户。
2. **89 / 100 食材未联动 TDEE / 身高 / 年龄 / 活动水平**：原引擎仅在 11 种 `staple` 中调用 `estimateDailyEnergyKcal`，其余 89 种食材无视身高、年龄、活动水平；48 种食材几乎未真正接入体重或餐次计算。
3. **默认 3 次/周训练下 41 / 100 食材在增肌与减脂模式下份量完全相同**：原蛋白系数采用 `workouts >= 4` 阶跃硬切，导致默认 `workouts = 3` 时增肌与减脂均为 `1.60 g/kg`，全部 25 种高蛋白食材与 9 种豆类等共计 41/100 食材完全同克重；`other` 类（橄榄油、可可粉）直接落入固定中位值。
4. **详情页文案静态假个性化**：`food_detail_page.dart` 中「为什么推荐吃它」「对身体的实际好处」「对健身的价值」均直接展示静态 JSON 文本，仅标题括号内拼接当前目标名；首页亦展示静态一句话。
5. **28 岁用户在猪里脊页看到「已启用特殊人群保守参考模式（或年龄不在 18–65 岁区间）」的根因**：原版仅有一个笼统的 `isSpecialPopulation` 布尔开关且与 `age < 18 || age > 65` 共用同一段合并提示语。一旦用户（含 28 岁健康成年人）误触或开启该开关，页面不仅会误导性展示 `（或年龄不在 18–65 岁区间）`，还会直接短路全部动态计算，使所有食材在增肌/减脂/维持健康下冻结为固定 `0.4` 插值。

### 2.2 第二至三阶段重构成果
- **用户资料与精准保护（`lib/domain/entities/user_profile.dart`）**：
  - 新增 `BiologicalSex`（`male`/`female`/`unspecified`，100% 兼容旧版 `user_profile_v1` JSON）、`isPregnantOrLactating`、`hasMedicalDietaryRestriction`、`bmi` 及 7 项精确 `ConservativeModeReason`。
  - 彻底分离「未填性别中性保守估算」与「特殊人群保护」：18–65 岁正常 BMI（`17.5–32.0`）健康成年人绝不误触发特殊人群警告；任一保护触发时仅展示实际命中的精确原因，绝不误报年龄区间。
- **每日营养需求引擎（`lib/domain/entities/daily_nutrition_targets.dart`、`lib/domain/services/nutrition_calculator.dart`）**：
  - 采用 Mifflin-St Jeor (1990) 计算 BMR、非运动活动系数 PAL + 按体重平滑折算的周训练能耗计算 TDEE、设定性别相关安全热量底线（绝不给出极端低卡节食）、增肌（温和盈余 + 保障蛋白与训练碳水）/ 减脂（温和缺口 + 上调蛋白护瘦体重 + 保住脂肪与碳水底线 + 低 BMI 自动取消缺口）/ 维持健康（能量平衡）三套完整每日能量与宏量（蛋白/脂肪/碳水）目标，并对 `BMI ≥ 30` 引入校准参考体重（AdjBW）。
- **100 种食材动态份量与差异化文案（`lib/domain/services/nutrition_calculator.dart`、`lib/domain/services/food_guidance_generator.dart`）**：
  - 全部 100 种食材（含橄榄油与无糖纯可可粉）均基于单餐能量/蛋白/脂肪/碳水预算动态计算；高蛋白食材按脂肪密度区分极瘦蛋白（如猪里脊减脂略升）与高脂蛋白（如三文鱼、全蛋减脂按单餐脂肪预算控量）；对小份食材引入 `1g`/`2g` 步长精度。
  - 依据目标、实算份量营养素及其占全天目标百分比、真实微营养素动态生成首页一句话与详情页「为什么推荐吃它？」「对身体的实际好处」「对当前健身目标的价值」，严格杜绝伪科学夸大表述与空值填 0。
- **界面联动升级**：
  - 引导页与「我的」新增生理性别选择；「我的」新增实时刷新的「每日参考营养目标（BMR/TDEE/建议热量/蛋白/脂肪/碳水/BMI）」卡片与分项「安全与特殊人群保护」开关（含旧版开关一键关闭入口）；首页与详情页接入动态文案与全天参考摘要。

### 2.3 验证结果
- `flutter analyze`：**`No issues found! (ran in 5.5s)`**（退出码 0）。
- `flutter test --reporter expanded`：**47 / 47 全部通过**（退出码 0，耗时 31s，纯离线；覆盖 12 大类营养计算、100 种食材全状态边界与合规校验、极端/`NaN`/缺失值安全测试、旧用户资料与收藏/历史保留及 28 岁猪里脊端到端 Widget 测试）。
- 未修改 `codemagic.yaml`、`ios/`、`pubspec.yaml` 或 `T3.6-IAP-01` 内购逻辑；未触发 Codemagic 构建；无敏感文件。

---

## 3. 历史已完成里程碑索引

- **`T4.1-FOOD-02`（`251eed8`，已推送 `origin/main`）**：扩容 50 → 100 种 USDA 官方核验食材，100/100 商业合规离线 WebP 全覆盖，修正虾类/牛里脊/西兰花等 USDA 引用，通过 50 → 100 升级时间戳保留测试。
- **`T4.1-FOOD-01`（`0fc1ce1`，已推送 `origin/main`）**：500 种食材总清单、20→50 扩库与首批实拍 WebP 体系。
- **`T3.6-IAP-01`（`9a89074`，已推送 `origin/main`）**：7 天试用与一次性买断永久 Pro 架构（待 App Store Connect 创建 `com.yinzhipeng.fitnessfood.pro`）。

---

## 4. 尚未完成的事项

1. **iPhone 真机回归验收未执行**：本地为 Windows 环境且本次按要求不自动触发 Codemagic 云端构建；待后续用户安排 `ios-adhoc-manual` 构建后，在已注册 iPhone 上实测 100 食材/100 实拍图、每日营养目标动态刷新与三大目标切换体验。
2. **App Store Connect 真实商品配置与 Sandbox 联调（`T3.6-IAP-01`）**：待按 `docs/IAP_GUIDE.md` 创建 `com.yinzhipeng.fitnessfood.pro` 后在真机验证。
3. **阶段 C 剩余 400 种食材**：保持 `pending_verification` 未导入，后续按需分批推进（`100 → 200 → 300 → 500`）。
