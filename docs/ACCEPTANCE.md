# 验收清单与测试状态 — 今天吃点啥

> 本文件严格区分「已完成并验证」「已配置但未验证」「尚未执行」的条目。禁止将「YAML 已创建」等同于「Codemagic 构建成功」，禁止在未实测的情况下勾选真机项，亦禁止虚报食材数据或图片覆盖率。

## 1. 环境说明（核验日期：2026-12-27）

- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（所有 AI Agent、Git、Flutter 与 Codemagic 操作均以此目录为准）
- **开发机 OS**：Windows 11（无 macOS / Xcode，无 Android SDK）
- **Flutter / Dart SDK**：Flutter `3.47.9` (stable) / Dart `3.13.7`（位于 `D:\tools\flutter\bin`）
- **本地自动化验证真实结果（英文工作副本，`T4.1-FOOD-01`）**：
  - `flutter pub get`：**已通过**（退出码 0，已注册 `assets/images/foods/`）
  - `flutter analyze`：**已通过**（`No issues found!`，退出码 0）
  - `flutter test --reporter expanded`：**已通过**（**41 / 41 全部通过**，退出码 0，纯离线运行）
  - `ios/Runner/Info.plist` XML 校验：**已通过**（`CFBundleDisplayName=今天吃点啥`、`CFBundleDevelopmentRegion=zh_CN`、`CFBundleLocalizations=[zh_CN, en]`、`ITSAppUsesNonExemptEncryption=False`）
  - `codemagic.yaml` 签名与 SDK 版本校验：**已通过**（保持 `flutter: 3.47.9`、证书 `"测试证书"`、描述文件 `fitness_food_adhoc_profile` 未改动）
  - `T3.6-IAP-01` 试用与内购逻辑校验：**未做任何破坏性修改**（全部 13 项内购/试用测试继续 100% 通过）

## 2. iOS 云端构建、内购与食材库交付状态

| 项目 | 配置内容 | 当前状态 |
|---|---|---|
| 唯一英文开发目录 | `C:\PycharmProjects\fitness_food_randomizer`（完整工程、Git 历史与文档） | **已完成并验证** |
| GitHub 私有仓库 | `https://github.com/yinzhipeng123/fitness-food-randomizer.git`（远端 `origin/main` 为 `527c915`；本地 `main` 含 `T3.6-IAP-01` 与 `T4.1-FOOD-01` 提交待确认推送） | **本地已完成，待确认推送** |
| iOS 应用配置 | Display Name=`今天吃点啥`，Bundle ID=`com.yinzhipeng.fitnessfood`，Version=`1.0.0` Build=`1`，Deployment Target=`15.0`，默认简体中文，全套无透明通道 AppIcon 与奶油白启动屏 | **本地已配置，待云端编译验证** |
| Codemagic 工作流 | `codemagic.yaml`（`ios-adhoc-release` + `ios-adhoc-manual`，macOS M2、`flutter: 3.47.9`、`xcode: latest`） | **保持未改动，待推送后可触发云端完整构建验证** |
| iOS Ad Hoc 代码签名 | 手动签名：证书 `测试证书`（Apple Distribution）、描述文件 `fitness_food_adhoc_profile`（Ad Hoc，Bundle ID=`com.yinzhipeng.fitnessfood`） | **Codemagic 凭据拉取阶段已通过匹配校验；Xcode 归档与 `.ipa` 导出签名待云端完整构建验证** |
| Apple 内购商品（`T3.6-IAP-01`） | 必选非消耗型：`com.yinzhipeng.fitnessfood.pro`（永久解锁 Pro）；可选：`com.yinzhipeng.fitnessfood.trial7d`（待核实 Tier 0） | **客户端代码与模拟验证已完成；App Store Connect 真实商品尚未创建、Sandbox 真机购买尚未执行** |
| 食材库阶段 A 500 清单（`T4.1-FOOD-01`） | `docs/catalog/food_catalog_500.json` + `docs/FOOD_CATALOG_500.md`（8 大分类配额 65/60/110/85/55/45/35/45 = 500，405 单食材 + 95 极简加工单品，零菜谱） | **已完成并自动化验证（50 已核验 + 450 `pending_verification`）** |
| 食材库阶段 B 50 食材 + 图片（`T4.1-FOOD-01`） | `assets/data/foods_v1.json`（`2.0.0-batch50`，50 种 USDA 核验单食材）+ `assets/images/foods/*.webp`（30 张经视觉与商业许可核验的 `560×420` 离线 WebP） | **已完成并自动化验证（实拍覆盖率 30/50 = 60.0%，其余 20 种优雅占位；未完成 500 种全量阶段 C）** |
| iOS IPA 产物与真机安装 | Codemagic 构建页下载 / 内置二维码安装或 HTTPS `manifest.plist` OTA | **尚未执行（Windows 本地无 Xcode，依赖云端构建后真机安装）** |

## 3. 自动化功能与质量验收矩阵

| 类别 | 验收项 | 状态 | 实际验证方式 |
|---|---|---|---|
| **工程与静态检查** | 英文路径下 `flutter analyze` 零问题 | **已完成并验证** | `flutter analyze` (`No issues found!`) |
| **随机推荐算法** | 全库与分类随机、过敏/排除/审核过滤、50 次零连重、空分类安全返回、目标权重与保底 | **已完成并验证** | `test/domain/food_randomizer_test.dart` |
| **营养计算引擎** | 分品类独立规则、体重/目标差异、生熟双向换算、营养折算、缺失值保 `null` 回退、极端值与特殊人群保护 | **已完成并验证** | `test/domain/nutrition_calculator_test.dart` |
| **500 清单与 50 食材完整性（`T4.1-FOOD-01`）** | 500 种总清单精确配额/唯一 ID/中英文名/零菜谱/450 待核验无虚构数值；50 种活跃食材唯一性、保留原 20 ID、USDA 来源日期、数值区间、零禁用夸大词 | **已完成并验证** | `test/data/seed_data_integrity_test.dart` |
| **图片存在性、WebP 与商业许可（`T4.1-FOOD-01`）** | `imageAsset` 文件存在、有效 RIFF/WEBP 头、30 张实拍图零重复/零孤儿文件、仅含 `CC0`/`Public domain`/`CC BY` 且零 `NC`/`ND`/`SA`/`GFDL` | **已完成并验证** | `test/data/seed_data_integrity_test.dart` |
| **SQLite、分类随机、别名搜索与升级兼容（`T4.1-FOOD-01`）** | 50 种幂等导入、8 大主分类 + 高蛋白随机无连重、新老中英文及别名搜索、`1.0.0-starter20` → `2.0.0-batch50` 升级 100% 保留既有收藏与历史、历史 20 条上限与清除重装 | **已完成并验证** | `test/data/sqlite_repositories_test.dart` |
| **离线图片加载、缺图回退与长名适配（`T4.1-FOOD-01`）** | 离线解码真实 WebP 无回退层、缺图资源不崩溃自动回退默认占位图、待补占位图正常展示、50 食材列表/收藏弹窗缩略图/长名称换行在 375×667 + 1.5x 字号下零溢出 | **已完成并验证** | `test/widget/food_image_and_catalog_ui_test.dart` |
| **核心端到端 UI 与适配** | 首次试用启动、离线引导、4 Tab、连点随机、收藏抽签、详情生熟切换、深色模式、375×667 小屏、1.5x 字号与减少动态效果 | **已完成并验证** | `test/widget/app_ui_test.dart` |
| **试用状态机与权益防绕过（`T3.6-IAP-01`）** | 5 状态精确边界、Pro 最高优先级、时钟回调防护、退款撤销、重启/前后台/断网容错、全屏硬锁防绕过、真实动态价格展示及 Debug/Release 严格隔离 | **已完成并验证** | `test/domain/trial_entitlement_engine_test.dart`、`test/data/entitlement_controller_test.dart`、`test/widget/entitlement_ui_test.dart` |
| **阶段 C（50 → 500 食材与剩余实拍图）** | 剩余 450 种食材营养核验与图片补齐 | **尚未执行（按计划分批推进）** | 待后续批次 |
| **真实 Apple StoreKit 与 iPhone 真机联调** | App Store Connect 商品创建、真机沙盒购买/恢复/撤销、真机图片流畅度与内存监控 | **尚未执行（待云端打包与真机安装）** | 待 iPhone 真机实测 |

## 4. iPhone 真机首次安装验收清单（待 IPA 安装后逐项勾选）

- [ ] 首次冷启动画面（奶油白背景 + 品牌图标）过渡自然无闪屏
- [ ] `[T3.6-IAP-01]` 首次启动展示 7 天试用页，点击「开始 7 天免费体验」后进入引导与首页并显示剩余试用天数
- [ ] 首次启动正常弹出个人资料引导页，填写/跳过均可顺利进入首页
- [ ] 首页全屏安全区适配（刘海屏/灵动岛、底部 Home Indicator 无遮挡溢出）
- [ ] `[T4.1-FOOD-01]` 首页随机卡片展示真实食材大幅摄影（30 种）或优雅占位图（20 种），不遮挡名称、营养与按钮，长名称正常换行
- [ ] 「全部」与 9 大分类（「高蛋白」「肉禽蛋」「蔬菜」「水果」「主食」「鱼虾海鲜」「豆类」「坚果」「乳制品」）随机流畅准确、无连续重复
- [ ] `[T4.1-FOOD-01]` 食材库展示 50 种食材，左侧缩略图清晰流畅，新老别名搜索（如「地瓜」「西红柿」「鳄梨」「奇异果」「洋芋」「鸡心豆」）准确
- [ ] 食材详情页 12 项内容完整，大图与来源/图片许可展示准确，生重/熟重切换与折算营养数值实时更新
- [ ] `[T4.1-FOOD-01]` 收藏列表及「从收藏中随机抽一个」弹窗复用相同食材缩略图，升级老版本后原有收藏完整保留
- [ ] 系统深色模式与手动深浅色切换正常
- [ ] 开启飞行模式（完全断网）后冷启动、50 种食材与 30 张本地实拍 WebP 全部秒开无破图
- [ ] 彻底关闭并重启 APP 后个人资料、过敏原、排除项、收藏与历史完整保留
- [ ] `[T3.6-IAP-01]` 试用到期后全屏锁定首页，不可通过返回/手势/重启绕过，拉取真实 App Store 价格并完成 Sandbox 购买、恢复与退款撤销验收
