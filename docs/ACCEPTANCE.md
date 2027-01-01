# 验收清单与测试状态 — 今天吃点啥

> 本文件严格区分「已完成并验证」「已配置但未验证」「尚未执行」的条目。禁止将本地测试通过等同于 iPhone 真机验收通过。

## 1. 环境说明（核验日期：2027-01-01，任务 `T4.4-REPO-01`）

- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（所有 AI Agent、Git、Flutter 与 CI 操作均以此目录为准）
- **开发机 OS**：Windows 11（本地无 macOS / Xcode，云端通过 GitHub Actions 标准 `macos-15` 执行 iOS Release Ad Hoc 编译）
- **Flutter / Dart SDK**：Flutter `3.47.9` (stable) / Dart `3.13.7`（位于 `D:\tools\flutter\bin`）
- **GitHub 仓库状态**：`https://github.com/yinzhipeng123/fitness-food-randomizer`（`PUBLIC`，分支 `main`，5 项 iOS 签名 Secrets 已配置并经 `T4.4-FOOD-01` Run `53070099638` 成功验证；`T4.4-REPO-01` 已完成 About 清空与 README 去宣传化）
- **本地自动化验证真实结果（英文工作副本，`T4.4-REPO-01`）**：
  - `flutter analyze`：**已通过**（`No issues found!`，退出码 0）
  - `flutter test`：**已通过**（**48 / 48 全部通过**，退出码 0，纯离线运行）
  - GitHub 远端展示与 CI 可用性核验：**已通过**（`description=""`、`homepageUrl=""`、`topics=[]`、`visibility="PUBLIC"`、工作流 `iOS Ad Hoc Release Build (T4.3-CI-01)` 保持 `active`、全部 5 项 Secrets 完整保留）

## 2. 食材库 300 扩容、图片、云端编译与核心系统交付状态

| 项目 | 配置内容 | 当前状态 |
|---|---|---|
| 唯一英文开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | **已完成并验证** |
| **300 种健康食材库（`T4.4-FOOD-01`）** | `assets/data/foods_v1.json`（`4.0.0-batch300`）：100% 原样保留既有 100 种 + 新增 200 种经 USDA SR Legacy / Foundation Foods 官方核验的独立单食材（`39/36/66/51/33/27/21/27`；`high_protein` 标签精选 100 种）；`food_catalog_500.json` 同步为 300 已核验 + 200 `pending_verification` | **已完成并通过 48/48 自动化测试验证** |
| **300 / 300 真实食材摄影 WebP（`T4.4-FOOD-01`）** | `assets/images/foods/*.webp` 共 300 张 `560×420` 离线 WebP（总计 `9.00 MB`，均重 `30.7 KB/张`），逐图人工目视复核，严格 `CC0`（140）/ `Public Domain`（88）/ `CC BY`（72）商业许可白名单，0 占位依赖、0 重复复用、6 项溯源字段全量登记于 `docs/DATA_SOURCES.md` | **已完成并通过 300/300 字节级/版权/离线解码测试** |
| **收藏与历史无损升级保护（`T4.4-FOOD-01`）** | `DatabaseSeeder` 事务内原位 `UPDATE` + `INSERT`，新增 `3.0.0-batch100 → 4.0.0-batch300` 升级回归测试断言原有收藏、随机历史及精确 `drawn_at` 时间戳 100% 保留 | **已完成并验证** |
| **营养计算引擎（`T4.2-NUTRITION-01`）** | 全部 300 种食材接入基于单餐预算的动态份量计算与目标差异化文案，全状态全目标及极端/`NaN` 输入边界全通过 | **已完成并验证** |
| **7 天试用与永久买断内购（`T3.6-IAP-01`）** | 客户端不可绕过门禁、状态机、StoreKit 接入与 Debug 隔离保持零回退；App Store Connect 商品配置与 Sandbox 实测待用户安排 | **客户端已完成并验证；ASC 商品待配置** |
| **GitHub Actions iOS Ad Hoc 编译（`T4.4-FOOD-01`）** | `.github/workflows/ios-build.yml`（标准 `macos-15`、仅 `workflow_dispatch`、Flutter `3.47.9`、`xcode_version=auto`） | **已完成并验证：Run `53070099638`（`success`，4m10s）产出 `ios-adhoc-ipa-v1.0.0+2-437d011`（`17.03 MB`）；工作流持续 `active`** |
| **GitHub 仓库去宣传化与低曝光整理（`T4.4-REPO-01`）** | `README.md` 精简为中性极简技术说明；GitHub About 清空 Description/Website/Topics 并关闭闲置 Wiki/Projects/Discussions；完整保留代码、数据、文档、测试、工作流与 5 项 Secrets | **已完成并经本地测试与 GitHub API 复核通过** |
| **300 种食材 iPhone 真机验收** | 需用户下载 `T4.4-FOOD-01` GitHub Actions IPA 安装至测试 iPhone 实测 | **待用户真机验收（未声称真机已通过）** |

## 3. 自动化功能与质量验收矩阵

| 类别 | 验收项 | 状态 | 实际验证方式 |
|---|---|---|---|
| **300 食材完整性与去重（`T4.4-FOOD-01`）** | 总数恰好 300（原 100 全保留 + 新 200）、ID/中英文名全局唯一、8 分类精确配额（`39/36/66/51/33/27/21/27`）、零菜谱、推荐理由/益处/食用建议/注意事项非空、建议摄入量合理 >0、零违禁伪科学文案、500 规划总表 300+200 对齐 | **已完成并验证** | `test/data/seed_data_integrity_test.dart` |
| **300 / 300 真实图片与版权（`T4.4-FOOD-01`）** | 300 张 `560×420` 有效 WebP 与食材 ID 1-to-1 对应、零孤儿/占位依赖、商业许可白名单（`CC0`/`PD`/`CC BY`）、零重复来源 URL、`docs/DATA_SOURCES.md` 300 条全登记、离线 `AssetImage` 解码与缺图优雅回退 | **已完成并验证** | `test/data/seed_data_integrity_test.dart`、`test/widget/food_image_and_catalog_ui_test.dart` |
| **数据库持久化与无损升级（`T4.4-FOOD-01`）** | 300 食材幂等导入、全量/8 大分类/`high_protein` 随机零连重、老 100 + 新 200 中英文与别名搜索、`2.0.0-batch50 → 4.0.0-batch300` 与 `3.0.0-batch100 → 4.0.0-batch300` 收藏/历史/精确时间戳 100% 保留 | **已完成并验证** | `test/data/sqlite_repositories_test.dart`、`test/domain/food_randomizer_test.dart` |
| **300 食材营养计算边界（`T4.2-NUTRITION-01` / `T4.4-FOOD-01`）** | 全部 300 种食材 × 全营养状态 × 增肌/减脂/维持健康与极端/`NaN` 输入：推荐份量有限且落在科学安全区间、目标差异化文案有效、零伪科学表述 | **已完成并验证** | `test/domain/nutrition_calculator_test.dart` |
| **UI 适配与 7 天试用内购（`T3.6-IAP-01`）** | 食材库显示「共 300 种匹配食材」、长名称换行、暗黑模式、`375×667` 小屏、`1.5x` 字体缩放零溢出、试用门禁防绕过与 Debug 隔离 | **已完成并验证** | `test/widget/app_ui_test.dart`、`test/widget/food_image_and_catalog_ui_test.dart`、`test/widget/entitlement_ui_test.dart` |
| **工程静态分析** | `flutter analyze` 0 错误 / 0 警告 / 0 提示 | **已完成并验证** | `flutter analyze` (`No issues found!`) |
| **iPhone 真机安装与交互验收** | 安装本次 `T4.4-FOOD-01` IPA 实测 300 食材图片展示、列表流畅度、随机/分类/搜索/收藏与覆盖安装数据保留 | **待用户真机验收** | 待用户下载 IPA 安装实测 |

## 4. 待用户真机验收事项清单

- [ ] `[T4.4-FOOD-01]` 下载本次 GitHub Actions 产出的 Ad Hoc `.ipa` 并覆盖安装到测试 iPhone，验证原有收藏记录、随机历史及个人身体资料完整保留
- [ ] `[T4.4-FOOD-01]` 打开「食材库」确认顶部显示 `共 300 种匹配食材`，快速上下滑动检查缩略图清晰度、加载流畅度及长名称排版无截断/溢出
- [ ] `[T4.4-FOOD-01]` 在「随机」页测试「全部」随机、8 大主分类随机及「高蛋白」筛选，随机抽取多款新增食材核对大图显示、推荐理由、营养益处、单次参考食用量与生熟/干重切换
- [ ] `[T4.4-FOOD-01]` 在「食材库」用别名（如 `牛小米龙`、`芭乐`、`沙葛`、`塔希尼酱`、`埃曼塔尔奶酪`、`tempeh`）搜索并收藏新增食材，验证「收藏」页展示与从收藏随机抽取正常
- [ ] `[T3.6-IAP-01]` 后续在 App Store Connect 创建 `com.yinzhipeng.fitnessfood.pro` 商品并完成 Sandbox 真机购买/恢复联调
