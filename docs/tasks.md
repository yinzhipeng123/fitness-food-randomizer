# 分阶段任务追踪（Tasks）— 今天吃点啥

## Phase 1：项目初始化（已完成）
- [x] 建立核心文档体系（AGENTS / README / PRODUCT / ARCHITECTURE / DATA_SCHEMA / NUTRITION_RULES / DATA_SOURCES / DECISIONS / ACCEPTANCE / tasks / AI_HANDOFF）
- [x] 初始化本地 Git 仓库
- [x] 初始化 Flutter 工程（iOS / Android）与依赖配置
- [x] 搭建主题体系、原创统一 WebP 占位图与 SQLite Schema + 种子导入机制

## Phase 2：完整交互界面（20 种核验示例食材 MVP，已完成）
- [x] 编写并核验首批 20 种真实健康食材（`assets/data/foods_v1.json`）
- [x] 完成引导页、首页「随机」、食材库、收藏、我的与食材详情页全部核心交互

## Phase 3：营养规则引擎与自动化测试（已完成）
- [x] 完成分品类营养规则引擎、生熟换算与随机推荐引擎
- [x] 完成 19 项单元测试、SQLite FFI 持久化测试、合规测试与 Widget 适配测试并全部通过

## Phase 3.5：iOS 云端编译（Codemagic）与内部真机测试配置（进行中）
- [x] 检查 Git 状态、分支、remote 与 GitHub CLI 状态（确认 `gh` 未登录、无既有 remote）
- [x] 正式确立唯一英文开发目录 `C:\PycharmProjects\fitness_food_randomizer`（包含完整工程、Git 历史、Codemagic 配置与文档，并清理全部旧中文路径引用）
- [x] 配置 iOS 工程：Display Name=`今天吃点啥`、Bundle ID=`com.yinzhipeng.fitnessfood`、Version `1.0.0+1`、Deployment Target `15.0`、默认简体中文、`ITSAppUsesNonExemptEncryption=false`
- [x] 生成全套无透明通道 iOS AppIcon（15 个尺寸 PNG）与奶油白启动画面（`LaunchScreen.storyboard` + `LaunchImage@1x/@2x/@3x`）
- [x] 编写 `codemagic.yaml`（`ios-adhoc-release` 自动签名 + `ios-adhoc-manual` 手动凭据备用）并加固 `.gitignore` 防止提交敏感签名文件
- [x] 在英文工作副本中实测 `flutter pub get`、`flutter analyze`（0 issues）与 `flutter test`（19/19 通过）
- [x] 绑定 GitHub 私有仓库 `origin` → `https://github.com/yinzhipeng123/fitness-food-randomizer.git` 并完成连通性与零敏感文件核验
- [x] `[T3.5-PUSH-01]` 统一本地分支为 `main` 并推送至 `origin/main`（首次推送 `8b47005`，收尾同步 `3e34552`）；已核实旧中文目录无独有未备份文件并已彻底删除
- [x] `[T3.5-SIGN-01]` 修复 Codemagic `ios-adhoc-manual` 手动签名证书引用错误（已将 `codemagic.yaml` 中 `ios_distribution_cert` 改为 `"测试证书"` 并保留 `fitness_food_adhoc_profile`；已在 `C:\PycharmProjects\fitness_food_randomizer` 完成 YAML 语法/签名校验、`flutter analyze`（0 issues）、`flutter test`（19/19 通过），并提交推送至 `origin/main`）
- [x] 用户在 Apple Developer Portal 与 Codemagic 完成 Bundle ID `com.yinzhipeng.fitnessfood`、Ad Hoc 描述文件（`fitness_food_adhoc_profile`）及 Apple Distribution 证书（`测试证书`）配置
- [x] 将 `codemagic.yaml` Flutter 版本从浮动 `stable` 锁定为 `3.47.9` 并推送至 `origin/main`（`527c915`），解决云端新版 `stable` 的 `deprecated_member_use` 静态分析拦截
- [ ] 触发 Codemagic `ios-adhoc-manual` 云端构建，产出 Ad Hoc `.ipa` 与构建日志
- [ ] 通过 Codemagic 构建页安装链接/二维码（或合规 HTTPS OTA）在已注册 iPhone 上完成安装与 12 项真机验收

## Phase 3.6：7 天免费试用与一次性永久买断内购系统（`T3.6-IAP-01`，客户端实现已完成，待 App Store Connect 配置与真机联调）
- [x] `[T3.6-IAP-01]` 核查 Apple App Review Guideline 3.1.1 及 App Store Connect 非消耗型 IAP 定价限制，输出合规方案与接入指南（`docs/IAP_GUIDE.md`、`ADR-011`）
- [x] `[T3.6-IAP-01]` 接入官方 `in_app_purchase` (`3.3.2`) + `in_app_purchase_storekit` (`0.4.17+1`) 并保持 `codemagic.yaml` 与现有签名引用完全不变
- [x] `[T3.6-IAP-01]` 实现纯 Dart 168 小时试用与权益状态机（`NOT_STARTED`/`TRIAL_ACTIVE`/`TRIAL_EXPIRED`/`PRO_UNLOCKED`/`ENTITLEMENT_CHECKING`）、防系统时间回调与优先级仲裁
- [x] `[T3.6-IAP-01]` 实现 `StoreKitPurchaseService`（实时拉取价格、购买/取消/失败/恢复/退款撤销核验）与隔离的 `MockPurchaseService`
- [x] `[T3.6-IAP-01]` 实现根级不可绕过门禁、首次启动试用页、首页非遮挡剩余天数条、试用到期全屏锁定页、隐私政策与购买说明页及仅 Debug 构建可见的 7 项测试模拟面板
- [x] `[T3.6-IAP-01]` 新增 13 项状态机/控制器/防绕过/Debug 隔离自动化测试，`flutter analyze`（0 issues）与 `flutter test`（32/32 全部通过）
- [ ] `[T3.6-IAP-01]` 用户在 App Store Connect 确认《付费 App 协议》并创建非消耗型商品 `com.yinzhipeng.fitnessfood.pro`（按需核实 `trial7d` 是否存在 ¥0 档位）
- [ ] `[T3.6-IAP-01]` 在 iPhone 真机 + Apple Sandbox 账户完成真实 StoreKit 价格拉取、购买、取消、恢复购买与退款撤销验收

## Phase 4：食材库扩容至 500 种与真实食材图片系统（`T4.1-FOOD-01`，阶段 A/B 已完成，阶段 C 进行中）
- [x] `[T4.1-FOOD-01]` **阶段 A**：建立 500 种独立健康食材结构化主清单（`docs/catalog/food_catalog_500.json` + `docs/FOOD_CATALOG_500.md`），严格匹配 8 大分类配额（65/60/110/85/55/45/35/45）、零重复命名、区分单食材与极简加工单品（零菜谱）、建立来源与图片许可核验机制；450 种待核验项标记 `pending_verification` 不展示虚构数据
- [x] `[T4.1-FOOD-01]` **阶段 B（营养与种子升级）**：完成首批 50 种高质量单食材（保留全部原 20 ID，新增 30 种）逐条核验 USDA FoodData Central SR Legacy/Foundation 数据并升级至 `assets/data/foods_v1.json`（`2.0.0-batch50`）；同步修复 `DatabaseSeeder` 事务内原位更新，确保从 `1.0.0-starter20` 升级至 `2.0.0-batch50` 时 100% 保留老用户收藏与历史
- [x] `[T4.1-FOOD-01]` **阶段 B（真实图片与 UI 升级）**：新增 `Food.imageAsset` 字段，接入 30 张经人工视觉核验与商业许可审查（仅 `CC0`/`Public domain`/`CC BY`）的 `560×420` 离线 WebP 实拍图（覆盖率 `30/50 = 60.0%`，其余 20 种保留原创优雅占位图不凑数）；优化首页大图、食材库左侧缩略图、详情页大图、收藏列表与「从收藏中随机抽中」弹窗缩略图、长名称 2 行换行省略及无崩溃缺图回退
- [x] `[T4.1-FOOD-01]` **阶段 B（自动化测试与文档验收）**：补充 500 清单配额/唯一性、50 食材完整性、8 大分类 + 高蛋白随机、新老别名搜索、WebP 存在性与商业许可、缺图回退、离线解码与升级收藏兼容测试；`flutter analyze`（0 issues）与 `flutter test`（41/41 全部通过）；保持 `codemagic.yaml`、Flutter `3.47.9` 与 `T3.6-IAP-01` 内购逻辑不变
- [ ] `[T4.1-FOOD-01]` **阶段 C（Batch 1 → 150 / Batch 2 → 300 / Batch 3 → 500）**：分批完成其余 450 种食材的 USDA/国标权威营养核验，并持续补齐高合规无版权风险真实 WebP 摄影图（目标逐步提升图片覆盖率并控制 IPA 体积）

## Phase 5：视觉优化与全量真机回归（待执行）
- [ ] 完成阶段 C 剩余食材合规摄影 WebP 图片补齐与视觉一致性复核
- [ ] 完成 iOS / Android 真机全量离线回归验收（含 50/500 食材大图与缩略图滑动内存实测）

## Phase 6：发布准备（需用户明确授权后执行）
- [ ] 完善正式商店素材、隐私政策与 App Store 提审检查清单（未经明确授权不自动提交审核）
