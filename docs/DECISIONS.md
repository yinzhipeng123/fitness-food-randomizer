# 关键技术与产品决策记录（ADR）

## ADR-001：纯离线架构与零第三方追踪
- **日期**：2026-12-24
- **决策**：完全离线运行，不引入 HTTP 网络库、后端服务、在线 AI API、广告 SDK 或用户行为统计 SDK。
- **原因**：满足「无需注册、零运维、保护隐私、飞机/地下健身房断网可用」的产品核心定位。

## ADR-002：SQLite + SharedPreferences 双存储分工
- **日期**：2026-12-24
- **决策**：
  - 使用 SQLite（`sqflite` + 测试/桌面端 `sqflite_common_ffi`）存储结构化且需搜索筛选的数据：分类表、食材主表、生熟营养状态表、收藏表、最近 20 次随机历史表。
  - 使用 `shared_preferences` 存储轻量用户配置：个人身体参数、健身目标、过敏原、不喜欢/排除 ID 列表、深浅主题模式、引导完成标记。
- **原因**：食材库后续将扩充至 400 种（含多生熟状态近 600–800 条营养状态记录），SQLite 提供稳定的中文模糊查询、索引过滤、事务迁移能力；用户配置项体量小且变更高频，`SharedPreferences` 读写简单且易于单测 Mock。

## ADR-003：同一食材的生熟状态采用主从表模型
- **日期**：2026-12-24
- **决策**：创建 `foods` 与 `food_nutrition_states` 一对多关系表，通过 `yield_from_base` 记录收率。
- **原因**：避免将「鸡胸肉（生）」与「鸡胸肉（熟）」拆成两个独立食材虚增数量，同时支持详情页一键切换生/熟重量口径并实时换算营养素。

## ADR-004：分类栏数据库驱动 + 兼容「高蛋白」快捷标签组
- **日期**：2026-12-24
- **决策**：`categories` 表支持两种记录：`kind = 'primary'`（9 大主分类）与 `kind = 'tag_filter'`（如「高蛋白」跨分类快捷标签）。首页随机筛选栏和食材库筛选栏统一由数据库读取。
- **原因**：同时满足首页快捷找「高蛋白」的健身高频需求，与食材库严格按 9 大主分类规划配额的数据规范，避免多处硬编码。

## ADR-005：营养未知值严格保存为 `NULL`
- **日期**：2026-12-24
- **决策**：所有营养素数值列允许 `NULL`；Dart 实体使用 `double?`；UI 统一渲染为「暂无数据」或 `—`，严禁自动转换为 `0`。
- **原因**：避免误导健身用户将「未测定」误解为「零脂肪 / 零碳水 / 零热量」。

## ADR-006：轻量状态管理（`ChangeNotifier` + `ListenableBuilder`）
- **日期**：2026-12-24
- **决策**：采用 Flutter SDK 内置的 `ChangeNotifier` 与 `ListenableBuilder` 管理应用状态，不引入 Riverpod/Bloc/GetX 等重型依赖。
- **原因**：应用交互简洁清晰、页面数少且完全离线；原生机制零学习成本、长期升级稳定、无代码生成维护负担。

## ADR-007：区分「不喜欢」与「排除」两级饮食偏好
- **日期**：2026-12-24
- **决策**：
  - **食物过敏原** 与 **排除食材**：在随机引擎中**严格排除**（概率为 0）。
  - **不喜欢的食材**：在随机引擎中**大幅降权**（乘以 0.15），并在 UI 明确说明两者区别，用户可随时将不喜欢的食材升级为彻底排除。
- **原因**：赋予「我的」页面中三个过滤配置各自清晰、不重叠的实际语义。

## ADR-008：测试环境 SQLite FFI 使用系统内置 SQLite（纯离线零下载）
- **日期**：2026-12-24
- **决策**：将 `sqflite_common_ffi` 置于 `dev_dependencies`，并在 `pubspec.yaml` 中通过 `hooks.user_defines.sqlite3` 配置 `source: system`（Windows 使用系统自带 `winsqlite3`，macOS/Linux 使用系统 `sqlite3`）；Widget 测试使用 `databaseFactoryFfiNoIsolate` 以兼容 `FakeAsync`。
- **原因**：既保证 iOS/Android 生产包仅依赖轻量原生 `sqflite`，又避免 `sqlite3` 3.x 默认构建钩子在执行 `flutter test` 时联网访问 GitHub 下载 DLL，实现 100% 离线、跨平台可复现的真实 SQLite 自动化测试。

## ADR-009：正式确立英文路径 `C:\PycharmProjects\fitness_food_randomizer` 为唯一有效开发目录
- **日期**：2026-12-24
- **决策**：正式将 `C:\PycharmProjects\fitness_food_randomizer` 确立为「今天吃点啥」项目的唯一有效本地开发目录；今后所有 AI Agent、Git、Flutter 与 Codemagic 操作均以此英文目录为准。早期中文初始化目录不再作为开发目录且不再同步代码，待最新提交确认推送至 GitHub 私有仓库 `yinzhipeng123/fitness-food-randomizer` 后即可安全清理，最终只保留单一活跃目录。
- **原因**：Flutter 3.47.9 在含中文工作路径下执行 `flutter analyze` 会触发 LSP `Content-Length` 字节计算异常；统一收敛至纯英文路径后 `flutter analyze` 与 `flutter test` 均 100% 正常通过，同时避免多目录并行导致 AI 或开发者操作错误目录。

## ADR-010：采用 Codemagic macOS 云端构建 + iOS Ad Hoc 内部真机分发
- **日期**：2026-12-24
- **决策**：
  - 使用唯一 Bundle Identifier `com.yinzhipeng.fitnessfood`（不复用已有其他项目标识），`IPHONEOS_DEPLOYMENT_TARGET = 15.0`，默认简体中文（`zh_CN` / `zh-Hans`），`ITSAppUsesNonExemptEncryption = false`。
  - 在仓库根目录维护 `codemagic.yaml`，提供主工作流 `ios-adhoc-release`（App Store Connect API 自动获取 Ad Hoc 签名文件）与备用工作流 `ios-adhoc-manual`（Codemagic Code Signing Identities 手动上传 `.p12` 与 `.mobileprovision`），两种方式均严格执行 `flutter analyze`、`flutter test`、SwiftPM/CocoaPods 条件适配、`xcode-project use-profiles` 与 `flutter build ipa --release`。
  - 所有签名凭据仅保存在 Codemagic 安全控制台，`.gitignore` 强制屏蔽 `.p12/.p8/.mobileprovision/.cer/.key` 等敏感文件。
- **原因**：本地为 Windows 环境无法直接运行 Xcode；Ad Hoc 分发面向已注册 UDID 的测试 iPhone，无需提交 App Store 审核即可通过 Codemagic 构建页或合规 HTTPS OTA 方式完成真机功能验收。

## ADR-011：7 天免费试用 + 一次性买断永久 Pro 架构与 Guideline 3.1.1 合规策略（`T3.6-IAP-01`）
- **日期**：2026-12-27
- **决策**：
  - 接入 Flutter 官方 `in_app_purchase` 与 `in_app_purchase_storekit`（默认 StoreKit 2，支持 iOS SwiftPM），设计纯 Dart 试用与权益状态机（`NOT_STARTED` / `TRIAL_ACTIVE` / `TRIAL_EXPIRED` / `PRO_UNLOCKED` / `ENTITLEMENT_CHECKING`，优先级 `已验证永久 Pro > 有效试用 > 试用到期`）。
  - 永久解锁使用唯一必选的非消耗型 IAP：`com.yinzhipeng.fitnessfood.pro`，价格完全由 App Store 实时返回，严禁硬编码；`com.yinzhipeng.fitnessfood.trial7d` 仅作为可选常量预留，不假设 App Store Connect 必然开放 ¥0 非消耗型档位，且不擅自切换为自动续费订阅。
  - 在 `WhatToEatApp` 根部通过 `MaterialApp.builder` 替换主 Navigator 实施不可绕过门禁（防返回键、手势、深层链接、前后台切换与重启绕过）；试用到期绝不删除 SQLite 收藏/历史或个人设置，清除个人资料亦绝不重置试用或 Pro 权益。
  - 所有 Debug 测试模拟入口严格以编译期 `kDebugMode` 与独立内存状态隔离，Release 构建完全禁用模拟购买与试用绕过，且生产本地存储拒绝写入或读取 `debugSimulated` 来源。
- **原因**：满足已确定的非订阅一次性买断商业模式、Apple App Review Guideline 3.1.1 透明披露要求与低维护无自建服务器原则，同时诚实保留纯本地离线试用防卸载重装的客观边界并在 `docs/IAP_GUIDE.md` 规划二期 Keychain / StoreKit 2 `AppTransaction` 增强路径。

## ADR-012：500 种健康单食材主清单、阶段 B 50 种 USDA 核验与高合规离线 WebP 图片体系（`T4.1-FOOD-01`）
- **日期**：2026-12-27
- **决策**：
  - 建立结构化 500 种健康单食材总清单（`docs/catalog/food_catalog_500.json` + `docs/FOOD_CATALOG_500.md`），严格匹配 8 大目标分类配额（肉禽与蛋类 65、鱼虾海鲜 60、蔬菜菌菇 110、水果莓类 85、全谷物与薯类 55、豆类及豆制品 45、坚果与种子 35、乳制品及其他 45），清晰区分 `single_whole_ingredient` 与 `minimally_processed_single_food`，零复合菜谱、零重复凑数；未核验条目统一标记 `pending_verification`，严禁提前写入虚构营养数值。
  - 保持现有 10 个 SQLite 分类 ID（含 `high_protein` 标签组）与原 20 种食材稳定 ID 不变，将应用活跃种子库由 `1.0.0-starter20`（20 种）升级至 `2.0.0-batch50`（50 种 USDA FDC SR Legacy/Foundation 核验单食材），并同步改造 `DatabaseSeeder` 为事务内原位 `UPDATE` + `INSERT`，彻底消除 `PRAGMA foreign_keys = ON` 下 `INSERT OR REPLACE` 可能触发 `ON DELETE CASCADE` 误删老用户收藏与随机历史的隐患。
  - 在 `Food` 实体增加 `imageAsset` 规范字段并在 `FoodImage` 引入按场景限宽解码（`cacheWidth: 256 / 960`）、`gaplessPlayback` 与无崩溃 `errorBuilder` 占位回退；仅采纳经人工视觉逐图复核且具备明确商业许可（`CC0` / `Public domain` / `CC BY`，零 `NC`/`ND`/`SA`/`GFDL`）的 `560×420` WebP 真实食材摄影，首批如实覆盖 **30 / 50（60.0%）**，其余 20 种保持优雅占位图等待阶段 C 补齐，绝不凑数。
- **原因**：在保证科学严谨性、商业版权零风险、安装包体积可控（当前 50 食材 + 30 WebP 约 `1.04 MiB`，推算 500 食材全图约 `15–17 MB`）及老用户升级数据零丢失的前提下，以可自动化验证的节奏推进 `20 → 50 → 300–500` 扩库。

## ADR-013：食材库从 50 扩容至 100 种、100/100 真实食材摄影全覆盖与 USDA 官方离线核验（`T4.1-FOOD-02`）
- **日期**：2026-12-28
- **决策**：
  - 保留全部原 50 种食材的稳定 `id`、中文名与分类归属，按 500 总清单 8 大分类精确 1/5 配额（13/12/22/17/11/9/7/9）新增 50 种独立健康单食材，将 `assets/data/foods_v1.json` 升级至 `3.0.0-batch100`（100 种活跃食材），同时保持 `docs/catalog/food_catalog_500.json` 中其余 400 种为 `pending_verification` 且**不提前导入应用**。
  - 直接对照美国农业部官方公有领域原始数据包（USDA FoodData Central SR Legacy 2018-04 与 Foundation Foods 2024-10-31）逐条核验全部 100 种食材每 100g 生熟态数值，彻底修正 `food_shrimp` 编号错位（`#175179` 生 / `#175180` 熟，移除误指溪红点鲑的 `#175181`）、`food_beef_tenderloin` 复合部位误引（修正为纯牛里脊瘦肉 `#171767` 生 / `#170641` 烤熟）、`food_broccoli` 熟态（`#169967` 新鲜水煮）、`food_pork_tenderloin` 熟态（`#168250`）、`food_sweet_corn` 熟态（`#169999`）及 `food_lowfat_milk`（`#170872`），并在 `docs/DATA_SOURCES.md` 保留全部可点击 USDA 官方查询链接。
  - 为原有 50 种中缺图的 20 种与新增 50 种全部补齐真实单一食材摄影，达成 **100 / 100（100%）** 实拍覆盖，0 种活跃食材依赖占位图；全部 100 张图片均满足严格商业许可白名单（`CC0`/`CC0 1.0` 60 张、`Public domain` 25 张、`CC BY 2.0/3.0/4.0` 15 张，零 `NC`/`ND`/`SA`/`GFDL`）、人工逐图视觉复核与一对一文件名映射，统一压缩为 `560×420` 离线 WebP（100 张合计 `2,908.3 KB` / `2.84 MB`，连同 JSON 与占位图合计约 `3.14 MB`），并在 `docs/DATA_SOURCES.md` 完整登记每张图片的 6 项版权溯源字段（食材 ID、文件名、作者、许可类型、许可链接、原始来源 URL）。
  - 继续沿用 `DatabaseSeeder` 事务内原位 `UPDATE` + `INSERT`（严禁删库重装或 `INSERT OR REPLACE` 触发外键级联删除），新增 `2.0.0-batch50` → `3.0.0-batch100` 升级回归测试，严格断言既有收藏、抽取历史及精确 `drawn_at` 时间戳 100% 保留。
- **原因**：在已通过真机验收的 50 种食材基础上实现翻倍扩库与 100% 真实视觉体验，消除早期文献引用错位隐患，确保老用户无损升级、商业版权零风险且 IPA 离线包体增量可控（仅约 `3.14 MB`）。

## ADR-014：营养计算引擎全量审计与目标驱动统一重构（`T4.2-NUTRITION-01`）
- **日期**：2026-12-28
- **决策**：
  - 扩充 `UserProfile` 引入生理性别 `BiologicalSex`（`male`/`female`/`unspecified`，100% 兼容旧版 `user_profile_v1` JSON）、独立特殊人群开关（`isPregnantOrLactating`、`hasMedicalDietaryRestriction`，保留旧版 `isSpecialPopulation` 向后兼容并提供一键关闭）以及精确触发原因枚举 `ConservativeModeReason`（`minorAge`/`olderAdultAge`/`pregnantOrLactating`/`medicalDietaryRestriction`/`manualSpecialPopulation`/`severeUnderweight`/`severeObesity`）。
  - 彻底修复「28 岁健康成年人在猪里脊页面误见或困惑于『已启用特殊人群保守参考模式（或年龄不在 18–65 岁区间）』」根因：分离「未填性别中性保守估算」与「特殊人群保护」，每种保守模式仅输出实际命中的精确触发原因，绝不误报年龄区间，且绝不误伤 18–65 岁正常 BMI 健康成年人。
  - 引入统一每日营养目标模型 `DailyNutritionTargets`（Mifflin-St Jeor 1990 BMR + PAL 与按体重折算的训练能耗 TDEE + 安全热量底线 + 增肌/减脂/维持健康三套完整能量与宏量策略 + 高 BMI 校准体重 AdjBW），实现性别、年龄、身高、体重、活动水平、每周训练频率、每日用餐次数与健身目标全参数真实联动。
  - 将全部 100 种食材（含原归类 `other` 的特级初榨橄榄油与无糖纯可可粉、高脂 vs 低脂高蛋白食材、牛油果、浓缩奶酪与淀粉豆类）统一接入基于单餐能量/蛋白/脂肪/碳水预算的动态份量引擎；新增纯 Dart 服务 `FoodGuidanceGenerator`，按当前目标、实际估算营养素及其占全天目标百分比动态生成首页一句话摘要及详情页「为什么推荐吃它？」「对身体的实际好处」「对当前健身目标的价值」，杜绝静态文案假个性化与伪科学表述。
- **原因**：彻底解决原有引擎中 89/100 食材未联动 TDEE、默认 3 次/周训练下增肌与减脂蛋白系数相同导致 41/100 食材份量无差异、详情页文案静态不变及保守模式文案笼统误导等核心体验缺陷。

## ADR-015：迁移 iOS 云端编译至公开仓库 GitHub Actions 标准 macOS Runner（`T4.3-CI-01`）
- **日期**：2026-12-28
- **决策**：
  - 经全历史 10 次提交（506 个 Git 对象）与工作区全量安全审计确认零证书、零私钥、零 API Key/Token/密码后，将 GitHub 仓库 `yinzhipeng123/fitness-food-randomizer` 转为 `PUBLIC`，以合法使用 GitHub Actions 公开仓库免费标准 macOS Runner 计算额度。
  - 新建 `.github/workflows/ios-build.yml`：采用标准 `macos-15` Runner（严禁 Larger Runner 与第三方付费服务）、仅保留 `workflow_dispatch` 手动触发（禁止 push/PR/定时自动触发）、固定 Flutter `3.47.9`、启用 Flutter/CocoaPods/SwiftPM 缓存、编译前强制执行 `flutter pub get` / `flutter analyze` / `flutter test --reporter expanded`。
  - 使用 macOS 原生 `security`、`PlistBuddy` 与 `plutil` 从 5 个 GitHub Actions Secrets（`IOS_CERTIFICATE_BASE64`、`IOS_CERTIFICATE_PASSWORD`、`IOS_PROVISIONING_PROFILE_BASE64`、`KEYCHAIN_PASSWORD`、`APPLE_TEAM_ID`）导入 Apple Distribution 证书与 Ad Hoc 描述文件，完成 Team ID、Bundle ID（`com.yinzhipeng.fitnessfood`）、Ad Hoc 设备列表、Entitlements 与过期校验，在临时工作副本中仅针对 `Runner` Target 的 `Release` 配置注入手动签名并动态生成 `ios/ExportOptions.plist`（绝不入库），导出带版本号/构建号/短 SHA 命名的 Ad Hoc `.ipa` 并保存为 7 天保留期 Artifact，结束后 `if: always()` 强制清理临时 Keychain 与签名材料。
  - 加固 `.gitignore` 屏蔽 `*.ipa`、`ios/ExportOptions.plist`、`*.keychain-db`、`build_logs/` 与 `dist/`；`codemagic.yaml` 仅保留作历史归档，不再作为必需构建依赖。
- **原因**：在 Windows 11 开发环境下实现长期零额外费用的 iOS Ad Hoc 真机测试流水线，彻底摆脱 Codemagic 付费编译限制，同时保持最高级别的证书安全与公开仓库零敏感泄露标准。

## ADR-016：食材库从 100 扩充至 300 种、300/300 真实摄影 WebP 全覆盖与无损升级交付（`T4.4-FOOD-01`）
- **日期**：2026-12-31
- **决策**：
  - 100% 字节级原样保留已真机验收通过的既有 100 种食材（稳定 ID、中文名、营养数据、分类及图片零改动），从 `docs/catalog/food_catalog_500.json` 按 8 大分类精确 3/5 配额（`39/36/66/51/33/27/21/27`）新增 **200 种**真实常见且具健康饮食参考价值的独立单食材，升级 `assets/data/foods_v1.json` 至 `4.0.0-batch300`（合计 **300 种**活跃食材，`high_protein` 标签精选 **100 种**），并同步 `food_catalog_500.json` 为 300 `verified` + 200 `pending_verification`（零虚构营养值）。
  - 全部 200 种新增食材每 100g 生/熟/干/即食态营养数值均直接程序化提取自 USDA FoodData Central SR Legacy (2018-04) 与 Foundation Foods (2024-10-31) 官方原始数据包，逐条人工审计排除糖浆罐头、油炸裹粉及不同品类混用，缺失纤维等字段严格保留 `null`，并针对干黑木耳、熟鸡爪、去皮熟鸭腿、纯油脂、香料粉、蜂蜜、低盐味噌及原味乳清蛋白粉等特殊状态配置精准可食口径与现实单次份量范围，全量文案独立撰写且经自动化扫描确认零伪科学或夸大宣传表述。
  - 为新增 200 种食材全部逐图目视复核并配备一对一、零重复、无水印/包装/成品菜肴且仅限 `CC0` / `Public Domain` / `CC BY` 商业白名单的真实单食材摄影（全库 300 张：`CC0` 140 张、`Public Domain` 88 张、`CC BY` 72 张），统一离线编码为 `560×420` WebP（全库 300 张合计 **`9.00 MB`**，均值 `30.7 KB/张`，连同 `foods_v1.json` `948.3 KB` 与占位图总计约 `9.93 MB`），全部 300 条 USDA 查询链接与 300 张图片 6 项版权溯源字段完整登记至 `docs/DATA_SOURCES.md`。
  - 保持现有 UI 交互、`T3.6-IAP-01` 试用内购与 `T4.2-NUTRITION-01` 营养计算引擎无缝兼容，新增 `3.0.0-batch100 → 4.0.0-batch300` SQLite 原位无损升级回归测试与全量 300 食材营养计算边界测试，验证通过后推送 `origin/main` 并触发 GitHub Actions `ios-build.yml` 产出可下载 Ad Hoc IPA。
- **原因**：大幅提升用户每日随机发现食材的新鲜度与实用覆盖度，同时在包体体积可控（<10 MB 食材资源）、商业版权零风险、营养数据零虚构及老用户收藏与历史零丢失的前提下完成端到端云端 IPA 交付。

## ADR-017：GitHub 公开仓库去宣传化与低曝光整理（`T4.4-REPO-01`）
- **日期**：2027-01-01
- **决策**：
  - 在保持 GitHub 仓库 `PUBLIC` 状态（以继续免费使用标准 `macos-15` Runner 进行 iOS Ad Hoc 编译）且完整保留全部 Flutter 源码、300 种食材与图片、`docs/` 协作/版权文档、测试套件、`.github/workflows/ios-build.yml` 及 5 项 GitHub Secrets 的前提下，主动最小化仓库首页对外展示信息。
  - 将根目录 `README.md` 精简为极简中性技术说明（移除产品名称、产品定位、核心特性宣传、商业模式展示与项目进度介绍，仅保留工作区名称与标准 Flutter 命令）。
  - 通过 GitHub API 清空仓库 About 区域的 `description`（`""`）、`homepage`（`""`）与全部 `topics`（`[]`），并关闭未使用的 `Wiki`、`Projects`、`Discussions` 面板，不删除任何 Git 历史提交，不重建仓库，不修改 Bundle ID 或 CI 签名/触发逻辑。
- **原因**：兼顾公开仓库零成本云端编译能力与最低对外曝光需求，避免在仓库首页主动暴露产品定位、功能卖点与商业计划。
