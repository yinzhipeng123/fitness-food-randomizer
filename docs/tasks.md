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

## Phase 4：食材库扩容至 500 种与真实食材图片系统（`T4.1-FOOD-01` / `T4.1-FOOD-02`，阶段 A/B 已完成，阶段 C 待按批推进）
- [x] `[T4.1-FOOD-01]` **阶段 A**：建立 500 种独立健康食材结构化主清单（`docs/catalog/food_catalog_500.json` + `docs/FOOD_CATALOG_500.md`），严格匹配 8 大分类配额（65/60/110/85/55/45/35/45）、零重复命名、区分单食材与极简加工单品（零菜谱）、建立来源与图片许可核验机制
- [x] `[T4.1-FOOD-01]` **阶段 B-1（20 → 50 种与首轮图片接入）**：完成首批 50 种单食材 USDA 核验升级（`2.0.0-batch50`）、修复 `DatabaseSeeder` 事务原位更新防收藏/历史丢失、接入 30/50 真实摄影 WebP 与 UI 升级，已推送 `0fc1ce1` 并经用户真机初步验收认可
- [x] `[T4.1-FOOD-02]` **阶段 B-2（50 → 100 种扩容与 USDA 深度核验）**：100% 保留原有 50 种稳定 ID、中文名与分类，按 8 大分类 1/5 等比配额（13/12/22/17/11/9/7/9）新增 50 种经 USDA FoodData Central SR Legacy / Foundation 官方原始数据集核验的独立单食材，升级至 `assets/data/foods_v1.json`（`3.0.0-batch100`）；彻底修正 `food_shrimp`（`#175179`/`#175180`，消除误指溪红点鲑的 `#175181`）、`food_beef_tenderloin`（`#171767`/`#170641`，消除复合部位误引）、`food_broccoli`（`#169967`）、`food_pork_tenderloin`（`#168250`）、`food_sweet_corn`（`#169999`）与 `food_lowfat_milk`（`#170872`）引用，并同步 `docs/catalog/food_catalog_500.json` 为 100 已核验 + 400 `pending_verification`（不提前导入剩余 400 种）
- [x] `[T4.1-FOOD-02]` **阶段 B-2（100 / 100 真实食材摄影全覆盖与版权登记）**：补齐原有 50 种缺失的 20 张 + 新增 50 种全部 50 张，达成 **100 / 100（100%）** 商业合规（仅 `CC0` 60 张、`Public domain` 25 张、`CC BY` 15 张，零 `NC`/`ND`/`SA`/`GFDL`）离线 `560×420` WebP 实拍照片覆盖（合计 `2,908.3 KB` / `2.84 MB`），每张图均完成人工视觉复核与文件名 1-to-1 对应，并在 `docs/DATA_SOURCES.md` 登记全部 100 种营养查询链接与 100 张图片全部 6 项版权溯源信息
- [x] `[T4.1-FOOD-02]` **阶段 B-2（升级数据保护与全量自动化测试）**：新增 `2.0.0-batch50` → `3.0.0-batch100` SQLite 升级回归测试（断言老用户收藏、抽取历史及精确 `drawn_at` 时间戳 100% 保留，新增 50 种可正常收藏与记录历史），同步升级 100 食材/100 图片存在性与版权登记/8 大分类与高蛋白随机/新老别名搜索/离线 WebP 解码测试；`flutter analyze`（`No issues found!`）与 `flutter test --reporter expanded`（**41/41 全部通过**）；保持 `codemagic.yaml`、Flutter `3.47.9`、Bundle ID 与 `T3.6-IAP-01` 内购逻辑不变
- [ ] `[T4.1-FOOD-02]` **100 种食材与 100/100 真实图片 iPhone 真机验收**：待用户安排下一次 Codemagic `ios-adhoc-manual` 构建后在真机完成全量视觉与滑动性能验收
- [ ] **阶段 C（100 → 200 → 300 → 500）**：分批完成其余 400 种 `pending_verification` 食材的权威营养核验与 100% 商业合规实拍 WebP 补齐

## Phase 4.2：营养计算引擎全量审计与目标驱动统一重构（`T4.2-NUTRITION-01`，代码/测试/文档已完成，待真机回归）
- [x] `[T4.2-NUTRITION-01]` **第一阶段（全项目审计）**：定位「增肌/减脂份量与文案一致」及「28 岁健康成年人在猪里脊页面误见/困惑于『特殊人群保守参考模式（或年龄不在 18–65 岁区间）』」根因（缺生理性别、89/100 食材未联动 TDEE、默认 3 次/周训练下增肌与减脂蛋白系数均为 `1.60` 导致 41/100 食材同份量、详情页文案静态复用、保守模式单开关文案笼统并直接短路动态计算）
- [x] `[T4.2-NUTRITION-01]` **第二阶段（统一引擎与动态文案重构）**：新增 `BiologicalSex`、`ConservativeModeReason`、`DailyNutritionTargets`（Mifflin-St Jeor 1990 BMR + PAL/训练能耗 TDEE + 安全热量底线 + 增肌/减脂/维持健康三套完整热量与 P/F/C 目标 + 高 BMI 校准体重 AdjBW）、全部 100 种食材单餐预算动态份量计算（含 `other` 油脂与可可粉、高脂/低脂蛋白分流、牛油果/奶酪/淀粉豆类细分）及 `FoodGuidanceGenerator`（按目标与实算营养占比动态生成首页摘要与详情页推荐理由/身体好处/健身价值）
- [x] `[T4.2-NUTRITION-01]` **第三阶段（精准特殊人群保护与 UI 接入）**：分离「未填性别中性保守估算」与「特殊人群保护」，按精确原因触发未成年（<18）、高龄（>65）、孕期/哺乳期、慢性病/医嘱、BMI 偏低（<17.5）/偏高（≥32.0）及旧版手动开关，绝不误伤正常成年人；升级引导页、「我的」页面（性别选择、每日参考营养目标动态卡片、清晰保护开关）、首页摘要与详情页
- [x] `[T4.2-NUTRITION-01]` **第四至五阶段（自动化测试、文档与 GitHub 推送）**：补充 12 大类全覆盖自动化测试（100 种食材全状态全目标边界校验、极端/NaN/缺失值兜底、旧用户资料与收藏/历史兼容、28 岁猪里脊 UI 端到端测试），同步更新 `docs/NUTRITION_RULES.md`、`docs/DECISIONS.md`（`ADR-014`）、`docs/tasks.md`、`docs/ACCEPTANCE.md` 与 `docs/AI_HANDOFF.md`
- [ ] `[T4.2-NUTRITION-01]` **iPhone 真机回归验收**：待通过 GitHub Actions 完成首次 Ad Hoc IPA 编译安装后在真机实测性别设置、每日营养目标动态刷新与增肌/减脂/维持健康切换体验

## Phase 4.3：GitHub Actions 免费 macOS 云端 iOS 编译迁移（`T4.3-CI-01`，配置与文档已完成，待用户配置 Secrets 并手动首编）
- [x] `[T4.3-CI-01]` **安全审计与仓库公开**：审计当前工作区及全部 10 次提交（506 个 Git 对象），确认零证书/私钥/Token/密码/UDID/Team ID 泄露，完善 `.gitignore`（新增屏蔽 `*.ipa`、`ios/ExportOptions.plist`、`*.keychain-db`、`build_logs/`、`dist/`），并将仓库 `yinzhipeng123/fitness-food-randomizer` 设为 `PUBLIC` 且经 `gh repo view` 与 GitHub API 双重验证
- [x] `[T4.3-CI-01]` **创建 `.github/workflows/ios-build.yml`**：仅启用 `workflow_dispatch` 手动触发、使用公开仓库免费标准 `macos-15` Runner（零 Larger Runner / 零付费服务）、固定 Flutter `3.47.9`、启用 Flutter/CocoaPods/SwiftPM 缓存、构建前执行 `flutter pub get` / `flutter analyze` / `flutter test --reporter expanded`、原生实现临时 Keychain + Apple Distribution 证书导入 + Ad Hoc 描述文件与 Bundle ID/Team ID/Entitlements 校验 + 动态 `ios/ExportOptions.plist` + `flutter build ipa --release` + `codesign` 校验 + 7 天保留期 IPA 与日志 Artifact 上传 + `if: always()` 签名材料强制清理
- [x] `[T4.3-CI-01]` **文档与本地验证**：新增 `docs/GITHUB_ACTIONS_GUIDE.md`（含 Windows 11 本地 Base64 转换与 OpenSSL 重新签发 `.p12` 指南）、更新 `docs/DECISIONS.md`（`ADR-015`）、`docs/ACCEPTANCE.md`、`docs/AI_HANDOFF.md`、`AGENTS.md` 与 `README.md`，通过严格 YAML 语法与内嵌脚本校验、`flutter analyze` 与全量 `flutter test`
- [x] `[T4.3-CI-01]` **用户配置 5 项 GitHub Secrets 并手动触发首次云端编译**：已完成 5 项 Secrets 配置，并已通过 GitHub Actions Run `52669104136` 成功验证免费标准 `macos-15` Ad Hoc IPA 云端签名构建

## Phase 4.4：食材库扩充至 300 种与 GitHub Actions 云端 iOS 构建交付（`T4.4-FOOD-01`）
- [x] `[T4.4-FOOD-01]` **任务 ID 核验与 100 → 300 扩容设计**：确认 `T4.4-FOOD-01` 全局唯一未占用，100% 保留原有已真机验收通过的 100 种食材，按 8 大分类精确 3/5 配额（`39/36/66/51/33/27/21/27`）新增 200 种真实独立健康单食材（零重复、零菜谱）
- [x] `[T4.4-FOOD-01]` **200 种新增食材 USDA 官方核验与个性化文案**：直接自 USDA FoodData Central SR Legacy & Foundation Foods 原始数据包提取每 100g 生/熟/干/即食态营养数据并逐条审计，针对干黑木耳/熟鸡爪/去皮鸭腿/油脂/香料/蜂蜜/蛋白粉等精准区分计量口径与合理份量范围，独立撰写自然、客观、零夸大简体中文文案并同步更新 `assets/data/foods_v1.json`（`4.0.0-batch300`）、`docs/catalog/food_catalog_500.json`（300 已核验 + 200 待核验）与 `docs/DATA_SOURCES.md`
- [x] `[T4.4-FOOD-01]` **300 / 300 真实食材摄影全覆盖与逐图目视复核**：为 200 种新增食材逐张人工目视复核并离线编码 `560×420` WebP（全库 300 张合计 `9.00 MB`，均重 `30.7 KB`；全部为 `CC0` 140 / `Public Domain` 88 / `CC BY` 72 商业白名单，0 占位图、0 重复复用、0 错图），全部 6 项版权溯源字段登记于 `docs/DATA_SOURCES.md`
- [x] `[T4.4-FOOD-01]` **300 食材全量自动化测试与 100→300 无损升级回归**：升级 `seed_data_integrity_test.dart`、`nutrition_calculator_test.dart`（300 食材全状态全目标与极端输入边界校验）、`sqlite_repositories_test.dart`（新增 `3.0.0-batch100 → 4.0.0-batch300` 收藏/历史/时间戳零丢失升级回归测试）、`food_image_and_catalog_ui_test.dart` 与 `app_ui_test.dart`，`flutter analyze` 零问题、全量 `flutter test` 48/48 通过
- [x] `[T4.4-FOOD-01]` **GitHub 推送与 GitHub Actions `ios-build.yml` 云端 Ad Hoc IPA 构建**：已推送 `437d011` 至 `origin/main` 并触发 Run `53070099638`（`completed / success`，4m10s），成功产出可下载 Artifact `ios-adhoc-ipa-v1.0.0+2-437d011`（`17.03 MB`）
- [ ] `[T4.4-FOOD-01]` **300 种食材与 300/300 实拍图 iPhone 真机验收**：待用户下载本次 GitHub Actions IPA 安装至测试 iPhone 完成真机体验验收

## Phase 4.4-REPO：GitHub 仓库去宣传化与低曝光整理（`T4.4-REPO-01`，已完成）
- [x] `[T4.4-REPO-01]` **唯一任务 ID 核验与仓库盘点**：确认 `T4.4-REPO-01` 全局唯一未占用，确认仓库内无多余宣传截图/展示素材/Releases/Wiki/自定义 OpenGraph 封面
- [x] `[T4.4-REPO-01]` **精简 `README.md` 为极简中性技术说明**：删除全部产品定位、核心特性宣传、商业计划展示与进度文案，仅保留仓库名、中性工作区说明与 3 条标准 Flutter 本地命令
- [x] `[T4.4-REPO-01]` **清空 GitHub About 展示元数据**：通过 GitHub API 清空 `description`（`""`）、清空 `homepage`（`""`）、清空全部 `topics`（`[]`），关闭闲置的 `Wiki`、`Projects` 与 `Discussions` 标签页；严格保留 `PUBLIC` 公开状态、全部 5 项 GitHub Secrets、`.github/workflows/ios-build.yml` 活跃可用状态与全部代码/食材/图片/文档/测试资产
- [x] `[T4.4-REPO-01]` **本地验证、推送 `origin/main` 与远端展示复核**：执行 `flutter analyze` 与 `flutter test`、核验 GitHub Actions 工作流与 5 项 Secrets 完整可用，普通推送后复核 GitHub 远端实际 About 与 README 展示效果

## Phase 5：视觉优化与全量真机回归（待执行）
- [ ] 完成阶段 C 剩余 200 种食材合规摄影 WebP 图片补齐与视觉一致性复核
- [ ] 完成 iOS / Android 真机全量离线回归验收（含 300/500 食材大图与缩略图滑动内存实测）

## Phase 6：发布准备（需用户明确授权后执行）
- [ ] 完善正式商店素材、隐私政策与 App Store 提审检查清单（未经明确授权不自动提交审核）
