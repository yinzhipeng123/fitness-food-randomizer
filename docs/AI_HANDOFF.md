# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2027-01-01
- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（**今后所有 AI Agent、Git、Flutter 与 CI 操作均必须以此英文目录为准**）
- **当前阶段**：Phase 1–3、`T3.5-SIGN-01`、`527c915`、`T3.6-IAP-01`（`9a89074`）、`T4.1-FOOD-01`（`0fc1ce1`）、`T4.1-FOOD-02`（`251eed8`）、`T4.2-NUTRITION-01`（`8b110cd`）、`T4.3-CI-01`（`3717dff`）与 `T4.4-FOOD-01`（`437d011`，300 食材 + 300/300 实拍 WebP + GitHub Actions Run `53070099638` 成功产出 `17.03 MB` Ad Hoc IPA）均已完成；**本次已完成任务 `T4.4-REPO-01`（GitHub 公开仓库去宣传化与低曝光整理：精简 `README.md` 为极简中性技术说明、清空 GitHub About 的 Description / Website / Topics 并关闭闲置展示标签，同时 100% 保留公开仓库、全部源码、300 食材及图片、协作/版权文档、测试、GitHub Actions 工作流与 5 项签名 Secrets）**。

---

## 1. 环境与关键配置快照

| 配置项 | 当前值 | 备注 |
|---|---|---|
| 唯一本地开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | 纯英文路径 |
| GitHub 仓库与可见性 | `https://github.com/yinzhipeng123/fitness-food-randomizer`（`PUBLIC`，分支 `main`） | 免费标准 `macos-15` Runner，5 项签名 Secrets 已配置生效 |
| 本地 Flutter / Dart SDK | Flutter `3.47.9` (stable) / Dart `3.13.7` | SDK 位于 `D:\tools\flutter\bin` |
| 主 iOS 云端编译方案 | `.github/workflows/ios-build.yml`（GitHub Actions，标准 `macos-15`、仅 `workflow_dispatch`、Flutter `3.47.9`、7 天 Artifact） | 完全脱离 Codemagic，绝不改为 push 自动触发 |
| App Display Name / Bundle ID | `今天吃点啥` / `com.yinzhipeng.fitnessfood`（iOS Deployment Target `15.0`） | 保持不变 |
| **当前活跃食材库与实拍图（`T4.4-FOOD-01`）** | **300 种** USDA 官方核验单食材（`4.0.0-batch300`）/ 500 总规划（余 200 种 `pending_verification` 未导入）；真实实拍 WebP **300 / 300（100.0%）**；`high_protein` 标签精选 **100 种** | 300 张 `560×420` WebP 共 **`9.00 MB`**（均重 `30.7 KB`）+ `foods_v1.json` `948.3 KB` ≈ **`9.93 MB`** 离线食材总资产 |
| 营养计算引擎（`T4.2-NUTRITION-01`） | 纯 Dart 统一引擎：`DailyNutritionTargets` + 全部 300 种食材单餐预算动态份量 + `FoodGuidanceGenerator` + 精确 `ConservativeModeReason` | 详见 `docs/NUTRITION_RULES.md` 与 `ADR-014` |

---

## 2. 最新任务完成记录：`T4.4-REPO-01`（2027-01-01）与 `T4.4-FOOD-01`（2026-12-31）

### 2.0 GitHub 仓库去宣传化与低曝光整理（`T4.4-REPO-01`）
- **精简 `README.md`**：删除全部产品定位、核心功能宣传、商业计划（7 天试用/内购）与里程碑展示文案，仅保留极简中性技术说明（仓库名称、`Flutter mobile workspace.` 及 3 条标准 Flutter 命令）。
- **清空 GitHub About 展示信息**：通过 GitHub API 将 `description` 设为 `""`、`homepage` 设为 `""`、`topics` 清空为 `[]`，并关闭闲置的 `Wiki`、`Projects`、`Discussions` 面板；仓库内无多余宣传截图/展示图/Releases/自定义 OpenGraph 封面。
- **能力零损耗确认**：严格保留 `PUBLIC` 公开状态、完整 Git 提交历史、App Bundle ID（`com.yinzhipeng.fitnessfood`）、全部 Flutter 源码与 300 种食材及图片、全部协作与版权文档（`AGENTS.md` / `docs/*`）、`.github/workflows/ios-build.yml`（`active`，未修改触发与签名逻辑）、全部 5 项 GitHub Secrets 及 48 项自动化回归测试。

### 2.1 食材库扩充：100 → 300 种（零破坏、零重复、零菜谱，`T4.4-FOOD-01`）
- **既有 100 种零改动保护**：原已真机验收通过的 100 种食材（稳定 ID、中文名、营养数据、分类、图片与既有修正记录）字节级原样保留。
- **新增 200 种精选健康单食材**：按 500 总规划精确 3/5 配额从 `docs/catalog/food_catalog_500.json` 补齐：
  - 肉禽与蛋类：`13 → 39`（+26）
  - 鱼虾与海鲜：`12 → 36`（+24）
  - 蔬菜与菌菇：`22 → 66`（+44）
  - 水果与莓类：`17 → 51`（+34）
  - 全谷物与薯类：`11 → 33`（+22）
  - 豆类及豆制品：`9 → 27`（+18）
  - 坚果与种子：`7 → 21`（+14）
  - 乳制品及其他：`9 → 27`（+18）
  - **合计**：`100 + 200 = 300` 种（`high_protein` 标签精选共 **100 种**）；`docs/catalog/food_catalog_500.json` 同步为 **300 `verified` + 200 `pending_verification`**。
- **USDA 官方数据核验与文案质量**：
  - 新增 200 种全部直接从 USDA FoodData Central SR Legacy (2018-04) & Foundation Foods (2024-10-31) 原始数据包自动化提取并人工逐条核对每 100g 宏量营养素与生/熟/干/即食状态，未知纤维等字段严格保持 `null`。
  - 专项精准修正：去皮熟鸭腿采用独立 USDA `#171113`（消除与鸭胸复用）、无糖纯豆浆采用 Foundation Foods `#1999630`、原味分离乳清蛋白粉采用 `#173180`（78.1g 蛋白）、干黑木耳 `#168581` 明确标示干重与 `8–20g` 单次份量、水煮鸡爪 `#171119` 明确标示熟重、纯油脂/香料/蜂蜜/低盐味噌配置合理小份上限；全面补充真实食用安全提醒（如木薯去皮煮透、杨桃肾病禁忌、蚕豆病禁忌、巴西坚果限硒、1 岁以下婴儿禁蜂蜜、黑木耳禁久泡等），零违禁伪科学用语。

### 2.2 300 / 300 真实食材摄影全覆盖与版权审计
- 为新增 200 种食材通过 Wikimedia Commons 多轮检索与**人工逐图目视复核**选出 200 张真实单一食材摄影（并在最终编码 QA 中将帝王蟹与黄豌豆两张瑕疵图替换为更精准的实拍原图），统一按 `560×420` 编码为离线 WebP（`assets/images/foods/<id>.webp`）。
- 全库 **300 / 300（100%）** 实拍图严格符合商业许可白名单：**`CC0` 140 张、`Public Domain` 88 张、`CC BY` 72 张**（0 张 `NC`/`ND`/`SA`/`GFDL`，0 重复来源 URL，0 占位图依赖）。
- 全部 300 条 USDA 查询链接与 300 张图片 6 项版权溯源信息已完整登记于 [`docs/DATA_SOURCES.md`](DATA_SOURCES.md)。

### 2.3 兼容迁移与全量自动化测试
- 新增 `3.0.0-batch100 → 4.0.0-batch300` SQLite 原位无损升级回归测试（`test/data/sqlite_repositories_test.dart`），验证老用户原有收藏、随机抽取历史及精确 `drawn_at` 时间戳 100% 保留。
- 全量升级 `seed_data_integrity_test.dart`、`nutrition_calculator_test.dart`（全部 300 种食材 × 全营养状态 × 3 目标 + 极端/`NaN` 输入边界校验）、`food_image_and_catalog_ui_test.dart` 与 `app_ui_test.dart`。
- 本地验证：`flutter pub get` 通过、`flutter analyze`（`No issues found!`）、`flutter test --reporter expanded`（**48 / 48 全部通过**）。

---

## 3. 历史已完成里程碑索引

- **`T4.4-FOOD-01`（`437d011`）**：食材库从 100 扩充至 300 种、300/300 商业合规离线 WebP 全覆盖、`100→300` 无损升级测试与 GitHub Actions Run `53070099638` 成功产出 `ios-adhoc-ipa-v1.0.0+2-437d011`（`17.03 MB`）。
- **`T4.3-CI-01`（`3717dff`）**：全历史安全审计、仓库公开与 GitHub Actions 免费标准 `macos-15` iOS Ad Hoc 编译迁移（已验证首编成功）。
- **`T4.2-NUTRITION-01`（`8b110cd`）**：营养计算引擎全量审计与目标驱动统一重构。
- **`T4.1-FOOD-02`（`251eed8`）**：扩容 50 → 100 种 USDA 官方核验食材与 100/100 实拍 WebP。
- **`T4.1-FOOD-01`（`0fc1ce1`）**：500 种食材总清单、20→50 扩库与首批实拍 WebP 体系。
- **`T3.6-IAP-01`（`9a89074`）**：7 天试用与一次性买断永久 Pro 客户端架构。

---

## 4. 尚未完成的事项

1. **iPhone 真机安装验收（`T4.4-FOOD-01`）**：待用户下载本次 GitHub Actions 产出的 Ad Hoc `.ipa` 安装至测试 iPhone，实测 300 食材图片展示、列表滑动性能、分类随机与覆盖安装收藏/历史保留。
2. **App Store Connect 真实内购商品配置与 Sandbox 真机联调（`T3.6-IAP-01`）**：待后续安排。
3. **阶段 C-2 剩余 200 种食材（300 → 500）**：待后续按需推进。
