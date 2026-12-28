# 验收清单与测试状态 — 今天吃点啥

> 本文件严格区分「已完成并验证」「已配置但未验证」「尚未执行」的条目。禁止将「YAML 已创建」等同于「Codemagic 构建成功」，禁止在未实测的情况下勾选真机项，亦禁止虚报食材数据、图片版权或图片覆盖率。

## 1. 环境说明（核验日期：2026-12-28，任务 `T4.2-NUTRITION-01`）

- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（所有 AI Agent、Git、Flutter 与 Codemagic 操作均以此目录为准）
- **开发机 OS**：Windows 11（无 macOS / Xcode，无 Android SDK）
- **Flutter / Dart SDK**：Flutter `3.47.9` (stable) / Dart `3.13.7`（位于 `D:\tools\flutter\bin`）
- **本地自动化验证真实结果（英文工作副本，`T4.2-NUTRITION-01`）**：
  - `flutter analyze`：**已通过**（`No issues found!`，退出码 0，耗时 5.5s）
  - `flutter test --reporter expanded`：**已通过**（**47 / 47 全部通过**，退出码 0，耗时 31s，纯离线运行）
  - `lib/domain/` 纯 Dart 分层校验：**已通过**（0 条 Flutter/SQLite/SharedPreferences 违规导入）
  - `codemagic.yaml`、iOS 工程、`pubspec.yaml` 与 `T3.6-IAP-01` 内购引擎校验：**零改动**
  - 敏感文件校验：**已通过**（0 条 `.p12`/`.p8`/`.mobileprovision`/`.cer`/`.key`/`.env` 被追踪或待提交）

## 2. 工程、内购、食材库与营养计算引擎交付状态

| 项目 | 配置内容 | 当前状态 |
|---|---|---|
| 唯一英文开发目录 | `C:\PycharmProjects\fitness_food_randomizer`（完整工程、Git 历史与文档） | **已完成并验证** |
| GitHub 私有仓库 | `https://github.com/yinzhipeng123/fitness-food-randomizer.git`（分支 `main`） | **本次 `T4.2-NUTRITION-01` 验证通过后将普通推送并核对远端 SHA** |
| iOS 应用配置与 Codemagic 工作流 | Display Name=`今天吃点啥`，Bundle ID=`com.yinzhipeng.fitnessfood`，`codemagic.yaml`（`flutter: 3.47.9`、手动签名 `"测试证书"` / `fitness_food_adhoc_profile`） | **保持未改动，本次未触发云端构建** |
| Apple 内购商品（`T3.6-IAP-01`） | 必选非消耗型：`com.yinzhipeng.fitnessfood.pro`（永久解锁 Pro）；可选：`com.yinzhipeng.fitnessfood.trial7d` | **客户端代码与 13 项模拟测试已通过；App Store Connect 真实商品尚未创建、Sandbox 真机购买未执行** |
| 食材库与 100/100 实拍图（`T4.1-FOOD-02`） | `assets/data/foods_v1.json`（`3.0.0-batch100`，100 种 USDA 官方核验单食材）+ `assets/images/foods/*.webp`（100 张商业合规 `560×420` 离线 WebP，0 占位依赖）+ 500 总规划（余 400 种 `pending_verification` 未导入） | **已完成并自动化验证（已推送 `251eed8`）** |
| 营养计算引擎统一重构（`T4.2-NUTRITION-01`） | `DailyNutritionTargets`（BMR/TDEE/每日热量范围/蛋白/脂肪/碳水）、`BiologicalSex`、精确 `ConservativeModeReason` 保护、100 种食材单餐预算动态份量、`FoodGuidanceGenerator` 目标差异化动态文案及 UI 联动 | **本地代码、文档与 47 项自动化测试全部通过；iOS 真机回归未执行** |
| iOS IPA 构建与真机安装验收 | 需用户安排 Codemagic `ios-adhoc-manual` 构建并在已注册 iPhone 上实测 | **尚未执行（Windows 无 Xcode 且本次任务明确禁止自动触发云端编译）** |

## 3. 自动化功能与质量验收矩阵

| 类别 | 验收项 | 状态 | 实际验证方式 |
|---|---|---|---|
| **工程与静态检查** | 英文路径下 `flutter analyze` 零问题、纯 Dart 领域层零越界依赖 | **已完成并验证** | `flutter analyze` (`No issues found!`) |
| **每日营养目标与三大健身目标（`T4.2-NUTRITION-01`）** | 同用户切换增肌/减脂/维持健康时每日能量、蛋白、脂肪、碳水均按科学公式正确变化且能量守恒；修改体重、身高、年龄、生理性别、活动水平、每周训练频率均正确更新 | **已完成并验证** | `test/domain/nutrition_calculator_test.dart` |
| **100 种食材动态份量与目标差异文案（`T4.2-NUTRITION-01`）** | 全部 100 种食材（含橄榄油与可可粉）接入单餐宏量/能量预算计算；每日餐次变化正确调整单次份量；同食材在不同目标下动态生成差异化推荐理由、身体好处与健身价值且零伪科学夸大词 | **已完成并验证** | `test/domain/nutrition_calculator_test.dart`、`test/widget/app_ui_test.dart` |
| **精准特殊人群保护与防误伤（`T4.2-NUTRITION-01`）** | 28 岁健康成年人在猪里脊等页面绝不误触发特殊人群或年龄区间提示；精准区分未成年（<18）、高龄（>65）、孕期/哺乳期、慢性病/医嘱、BMI 偏低（<17.5）/偏高（≥32.0）、旧版手动开关与「未填性别中性保守估算」；极端/负数/`NaN`/`Infinity`/缺失数据安全兜底 | **已完成并验证** | `test/domain/nutrition_calculator_test.dart`、`test/widget/app_ui_test.dart` |
| **生熟换算与 51 种多状态校验（`T4.2-NUTRITION-01`）** | 全部多状态食材生重/熟重/干重双向换算可逆准确，按建议份量折算营养精准 | **已完成并验证** | `test/domain/nutrition_calculator_test.dart` |
| **旧资料兼容与收藏/历史保护（`T4.1-FOOD-02` / `T4.2-NUTRITION-01`）** | 升级保留旧版 `user_profile_v1`、50→100 收藏记录、抽取历史及精确 `drawn_at` 时间戳，新增性别与保护开关后读写持久化零丢失 | **已完成并验证** | `test/data/sqlite_repositories_test.dart` |
| **100 食材完整性、USDA 核验与 100/100 版权图片（`T4.1-FOOD-02`）** | 100 食材唯一性/8 分类配额、虾类/牛里脊/西兰花修正、100/100 WebP 存在性/商业许可白名单与 `DATA_SOURCES.md` 登记 | **已完成并验证** | `test/data/seed_data_integrity_test.dart`、`test/widget/food_image_and_catalog_ui_test.dart` |
| **随机推荐算法、UI 适配与 7 天试用内购（`T3.6-IAP-01`）** | 50 次零连重、过敏/排除过滤、暗黑模式/375×667/1.5x 字号零溢出、试用状态机与防绕过锁页、Debug 隔离 | **已完成并验证** | `test/domain/food_randomizer_test.dart`、`test/domain/trial_entitlement_engine_test.dart`、`test/data/entitlement_controller_test.dart`、`test/widget/entitlement_ui_test.dart` |
| **iPhone 真机全量回归与阶段 C（100 → 500）** | 100 食材 + 重构营养引擎 iPhone 真机验收、App Store Connect 真实内购联调、剩余 400 种食材核验 | **尚未执行** | 待后续真机打包与阶段 C 批次 |

## 4. iPhone 真机回归验收清单（待下一次 IPA 安装后逐项勾选）

- [ ] `[T4.2-NUTRITION-01]` 28 岁健康成年人（男/女，正常 BMI）打开「猪里脊」详情页不出现特殊人群保守模式或年龄区间误报，并可在切换「增肌 / 减脂 / 维持健康」后直观看到份量、推荐理由、身体好处与健身价值同步更新
- [ ] `[T4.2-NUTRITION-01]` 在「我的」中修改生理性别、体重、身高、年龄、活动水平、训练频率与每日餐次后，「每日参考营养目标」卡片（BMR / TDEE / 建议热量 / 蛋白 / 脂肪 / 碳水）即时动态刷新
- [ ] `[T4.2-NUTRITION-01]` 未填写性别时显示温和的中性估算提示而非误报特殊人群；开启孕期/哺乳期或医嘱保护、或输入未成年/高龄/极端 BMI 时准确展示对应触发原因
- [ ] `[T4.1-FOOD-02]` 覆盖安装升级后，旧版用户资料、收藏记录、随机历史与时间戳完整保留，100 种食材与 100/100 离线实拍图流畅无破图
- [ ] `[T3.6-IAP-01]` 7 天试用、到期全屏锁定页与真实 App Store 价格/Sandbox 购买恢复流程真机验证通过
