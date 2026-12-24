# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2026-12-24
- **当前阶段**：Phase 1（初始化）、Phase 2（20 种示例食材完整交互界面）、Phase 3（营养规则引擎与自动化测试）**已完成并通过首轮验证**；下一阶段进入 **Phase 4（食材库分批扩充：20 → 100）** 与 **Phase 5（真实摄影素材与真机验证）**。
- **开发机环境**：Windows 11，Flutter `3.47.9` (stable) / Dart `3.13.7`（SDK 路径：`D:\tools\flutter\bin`），本机无 macOS/Xcode，无 Android SDK。

---

## 1. 已完成内容

1. **完整文档体系**：建立 `AGENTS.md`、`README.md` 及 `docs/` 下全部 9 份核心文档（PRD、架构、Schema、营养与随机规则、来源登记表、ADR 决策、验收清单、任务追踪、本交接文档）。
2. **Flutter 分层工程与离线持久化**：
   - 严格区分 `core/`、`domain/`（纯 Dart，零 Flutter/SQLite 依赖）、`data/`（SQLite + SharedPreferences）、`presentation/`（奶油白浅色/深色主题、`AppController`、可复用组件与 6 个完整页面）。
   - SQLite Schema v1 包含 `app_meta`、`categories`、`foods`、`food_nutrition_states`、`favorites`、`random_history`，支持同一食材多生熟状态与自动裁剪最近 20 条随机历史。
   - `assets/images/placeholder_food.webp`（原创极简摄影质感占位图，5.8 KB，非卡通/非 Emoji）。
3. **20 种已核验示例食材（`assets/data/foods_v1.json`）**：
   - 覆盖 8 大日常主分类（肉禽 2、鱼虾海鲜 3、蔬菜菌菇 3、水果莓类 3、谷物薯类 3、豆类 2、坚果 2、乳制品与蛋类 2）+「高蛋白」跨分类标签组，保留 `other` 分类供 Phase 4 扩展。
   - 数据全部核对 USDA FoodData Central SR Legacy / Foundation Foods，每条包含完整 8 问解读文案、过敏原、来源、版本号与核验日期，经自动化合规测试确认零禁用夸大词。
4. **完整可运行 UI 与核心业务**：
   - 首次启动引导页（可填写或默认跳过）
   - 首页「随机」（数据库驱动分类胶囊、单食材主卡、个性化份量、0.55s 可随时打断的切换动画、尊重减少动态效果、收藏/详情入口、友好空状态）
   - 食材库（中文名/别名/英文实时搜索 + 分类筛选 + 过敏/排除提示）
   - 收藏（列表管理 + 「从收藏中随机抽一个」弹窗）
   - 我的（身体参数、健身目标、训练频率、活动水平、每日餐次、特殊人群保守模式、过敏原、不喜欢/排除管理、深浅色切换、隐私说明与一键清除本机数据）
   - 食材详情页（完整 12 个模块、生熟状态切换与实时重量/营养换算、可展开透明计算依据）
5. **自动化验证结果**：
   - `dart analyze`：**0 errors, 0 warnings, 0 infos（`No issues found!`）**
   - `flutter test --reporter expanded`：**19 / 19 全部通过**（涵盖随机引擎、营养计算与边界/缺失值/特殊人群、种子数据合规、真实 SQLite FFI 持久化与重启恢复、Widget 端到端交互、空分类状态、深色模式、375×667 小屏、1.5x 字号缩放与减少动态效果）。

---

## 2. 已知问题与待处理限制

1. **iOS / Android 真机与模拟器编译未执行**：当前开发机为 Windows 且未安装 Android SDK，也无 macOS/Xcode，故**尚未**在 iOS/Android 模拟器或真机上运行验证（已如实记录于 `docs/ACCEPTANCE.md`）。
2. **`flutter analyze` 在含中文工作目录路径下的 SDK Bug**：在当前路径 `C:\PycharmProjects\食品随机APP` 直接执行 `flutter analyze` 时，Flutter 3.47.9 的 LSP 客户端会出现 UTF-8 字节长度计算错误导致 `LspByteStreamServerChannel FormatException`；使用同一套 `analysis_options.yaml` 的 **`dart analyze` 完全正常且 0 问题通过**。若将来将仓库移至纯英文路径（如 `C:\PycharmProjects\what_to_eat_today`），`flutter analyze` 也会恢复正常。
3. **正式食材实拍照片暂未替换**：当前 20 种食材统一使用 `assets/images/placeholder_food.webp` 占位资源，按计划在 Phase 5 统一替换为经许可登记的真实食材摄影 WebP 图片。
4. **食材库当前仅收录首批 20 种**：`其他常见食材`（`other`）分类在首批中为空（已设置为不在首页随机栏展示，仅在食材库保留），待 Phase 4 按 `20 → 100 → 200 → 300 → 400` 分批扩充。

---

## 3. 下一阶段建议计划（Phase 4 首批扩充：20 → 100）

1. **扩充至 100 种经核验食材**：按规划分类配额等比例新增 80 种大众日常健康食材（肉禽、鱼虾海鲜、蔬菜菌菇、水果莓类、谷物薯类、豆类、坚果种子、乳蛋及其他），升级 `seedVersion` 至 `1.1.0-batch100` 以触发本地 SQLite 幂等增量更新（保留用户收藏与历史）。
2. **同步扩展自动化守卫测试**：更新 `test/data/seed_data_integrity_test.dart` 验证 100 种食材零重复、生熟收率合理、营养未知值为 `null`、来源登记完整且零夸大文案，同时更新 `docs/DATA_SOURCES.md`。
3. **补齐真机/平台验证条件**：在配备 Android SDK 或 macOS + Xcode 的机器上执行真机离线验收并更新 `docs/ACCEPTANCE.md`。
