# 验收清单与测试状态 — 今天吃点啥

> 本文件严格区分「已完成并验证」「已配置但未验证」「尚未执行」的条目。禁止将「YAML 已创建」等同于「Codemagic 构建成功」，禁止在未实测的情况下勾选真机项。

## 1. 环境说明（核验日期：2026-12-26）

- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（所有 AI Agent、Git、Flutter 与 Codemagic 操作均以此目录为准）
- **开发机 OS**：Windows 11（无 macOS / Xcode，无 Android SDK）
- **Flutter / Dart SDK**：Flutter `3.47.9` (stable) / Dart `3.13.7`（位于 `D:\tools\flutter\bin`）
- **本地自动化验证真实结果（英文工作副本）**：
  - `flutter pub get`：**已通过**（退出码 0）
  - `flutter analyze`：**已通过**（`No issues found!`，退出码 0，彻底解决原中文路径 LSP 异常）
  - `flutter test --reporter expanded`：**已通过**（**19 / 19 全部通过**，退出码 0，纯离线运行）
  - `ios/Runner/Info.plist` XML 校验：**已通过**（`CFBundleDisplayName=今天吃点啥`、`CFBundleDevelopmentRegion=zh_CN`、`CFBundleLocalizations=[zh_CN, en]`、`ITSAppUsesNonExemptEncryption=False`）
  - `codemagic.yaml` 语法与签名配置校验：**已通过**（UTF-8 无 BOM，Dart `package:yaml` 解析通过；已锁定 `flutter: 3.47.9`，`ios-adhoc-manual` 证书为 `"测试证书"`、描述文件为 `fitness_food_adhoc_profile`，`BUNDLE_ID` 与 Xcode 工程一致）

## 2. iOS 云端构建与真机安装状态

| 项目 | 配置内容 | 当前状态 |
|---|---|---|
| 唯一英文开发目录 | `C:\PycharmProjects\fitness_food_randomizer`（完整工程、Git 历史与文档） | **已完成并验证** |
| GitHub 私有仓库 | `https://github.com/yinzhipeng123/fitness-food-randomizer.git`（分支 `main` 已追踪并同步至 `origin/main`） | **已完成并验证** |
| iOS 应用配置 | Display Name=`今天吃点啥`，Bundle ID=`com.yinzhipeng.fitnessfood`，Version=`1.0.0` Build=`1`，Deployment Target=`15.0`，默认简体中文，全套无透明通道 AppIcon 与奶油白启动屏 | **本地已配置，待云端编译验证** |
| Codemagic 工作流 | `codemagic.yaml`（`ios-adhoc-release` + `ios-adhoc-manual`，macOS M2、`flutter: 3.47.9`、`xcode: latest`） | **`T3.5-SIGN-01` 推送后已通过云端签名检查；因旧配置 `flutter: stable` 产生 18 条 `deprecated_member_use` info 导致 `flutter analyze` 失败；本地已锁定 `flutter: 3.47.9` 并通过校验，待确认推送后复测** |
| iOS Ad Hoc 代码签名 | 手动签名已确认存在：证书 `测试证书`（Apple Distribution）、描述文件 `fitness_food_adhoc_profile`（Ad Hoc，Bundle ID=`com.yinzhipeng.fitnessfood`） | **Codemagic 凭据拉取阶段已通过匹配校验；Xcode 归档与 `.ipa` 导出签名待下次云端完整构建验证** |
| iOS IPA 产物与 OTA 安装 | Codemagic 构建页下载 / 内置二维码安装或 HTTPS `manifest.plist` OTA | **尚未完成（依赖云端首次成功构建）** |

## 3. 自动化功能与质量验收矩阵

| 类别 | 验收项 | 状态 | 实际验证方式 |
|---|---|---|---|
| **工程与静态检查** | 英文路径下 `flutter analyze` 零问题 | **已完成并验证** | `flutter analyze` (`No issues found!`) |
| **随机推荐算法** | 主分类与「高蛋白」标签随机、过敏/排除/审核过滤、50 次零连重、空分类安全返回、目标权重与保底 | **已完成并验证** | `test/domain/food_randomizer_test.dart` |
| **营养计算引擎** | 分品类独立规则、体重/目标差异、生熟双向换算、营养折算、缺失值保 `null` 回退、极端值与特殊人群保护 | **已完成并验证** | `test/domain/nutrition_calculator_test.dart` |
| **数据与合规校验** | 20 种首批食材唯一性、数值范围、来源日期、图片文件存在与零禁用夸大词 | **已完成并验证** | `test/data/seed_data_integrity_test.dart` |
| **SQLite 与持久化** | 幂等种子导入、中文/别名/英文搜索、收藏、历史 20 条上限、模拟重启恢复与一键清除 | **已完成并验证** | `test/data/sqlite_repositories_test.dart` |
| **UI 与适配** | 离线启动引导、4 Tab、连点随机、收藏抽签、详情生熟切换、深色模式、375×667 小屏、1.5x 字号与减少动态效果 | **已完成并验证** | `test/widget/app_ui_test.dart` |

## 4. iPhone 真机首次安装验收清单（待 IPA 安装后逐项勾选）

- [ ] 首次冷启动画面（奶油白背景 + 品牌图标）过渡自然无闪屏
- [ ] 首次启动正常弹出个人资料引导页，填写/跳过均可顺利进入首页
- [ ] 首页全屏安全区适配（刘海屏/灵动岛、底部 Home Indicator 无遮挡溢出）
- [ ] 「全部」随机连续点击流畅、无连续重复
- [ ] 各分类（「高蛋白」「肉禽」「蔬菜」「水果」「主食」「鱼虾海鲜」「豆类」「坚果」「乳制品」）随机准确
- [ ] 食材详情页 12 项内容完整，生重/熟重切换与折算营养数值实时更新
- [ ] 个性化参考份量明确显示重量口径（生重/熟重/干重/可食部）与免责声明
- [ ] 收藏、取消收藏及「从收藏中随机抽一个」正常
- [ ] 食材库中文名与别名搜索（如「地瓜」「鸡脯肉」「覆盆子」）正常
- [ ] 系统深色模式与手动深浅色切换正常
- [ ] 开启飞行模式（完全断网）后冷启动与全部功能均正常可用
- [ ] 彻底关闭并重启 APP 后个人资料、过敏原、排除项、收藏与历史完整保留
