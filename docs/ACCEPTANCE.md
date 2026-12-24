# 验收清单与测试状态 — 今天吃点啥

> 本文件严格区分「已通过自动化验证」与「尚未执行的真机/平台验证」。禁止在未实测的情况下勾选真机项。

## 1. 环境说明（核验日期：2026-12-24）

- **开发机 OS**：Windows 11（无 macOS / Xcode，无 Android SDK）
- **Flutter / Dart SDK**：Flutter `3.47.9` (stable) / Dart `3.13.7`（位于 `D:\tools\flutter\bin`）
- **已执行命令与真实结果**：
  - `dart analyze`：**通过**（`No issues found!`，退出码 0；注：`flutter analyze` 在当前含中文字符的工作目录路径 `食品随机APP` 下会触发 Flutter 3.47.9 LSP 客户端 `Content-Length` 字节计算 Bug 导致 `FormatException`，详见 `docs/AI_HANDOFF.md` 已知问题，使用同一套 `analysis_options.yaml` 的 `dart analyze` 无此 Bug 且零问题通过）
  - `flutter test --reporter expanded`：**通过**（**19 / 19 全部通过**，退出码 0，耗时约 37 秒，纯离线执行）
- **未执行项目**：iOS 模拟器/真机编译运行、Android 模拟器/真机编译运行（受本机缺少 macOS/Xcode 与 Android SDK 限制）。

## 2. 功能与质量验收矩阵

| 类别 | 验收项 | 状态 | 实际验证方式 |
|---|---|---|---|
| **工程与静态检查** | `dart analyze` 零 error / 零 warning / 零 info | **已通过** | `dart analyze` (`No issues found!`) |
| **工程与静态检查** | `flutter analyze` | **受路径 Bug 阻塞** | 见已知问题（中文路径触发 Flutter 3.47.9 LSP Bug） |
| **随机推荐算法** | 随机结果严格符合主分类与「高蛋白」标签分类 | **已通过** | `test/domain/food_randomizer_test.dart` |
| **随机推荐算法** | 排除过敏原匹配食材、用户排除食材及非 `approved` 食材 | **已通过** | `test/domain/food_randomizer_test.dart` |
| **随机推荐算法** | 候选 ≥ 2 时严格不连续重复（50 次连抽零连重） | **已通过** | `test/domain/food_randomizer_test.dart` |
| **随机推荐算法** | 空分类与全过滤空状态安全返回不崩溃 | **已通过** | `food_randomizer_test.dart` + `app_ui_test.dart` |
| **随机推荐算法** | 增肌/减脂/维持目标加权生效，且保留最低保底权重不排除任何类别 | **已通过** | `test/domain/food_randomizer_test.dart` |
| **营养计算引擎** | 高蛋白、主食、蔬菜、水果、坚果、豆类、乳制品分品类独立规则 | **已通过** | `test/domain/nutrition_calculator_test.dart` |
| **营养计算引擎** | 不同体重（52 kg vs 88 kg）份量差异计算 | **已通过** | `test/domain/nutrition_calculator_test.dart` |
| **营养计算引擎** | 不同健身目标（增肌 vs 减脂）主食/坚果/蔬菜份量差异 | **已通过** | `test/domain/nutrition_calculator_test.dart` |
| **营养计算引擎** | 生熟重量双向换算与按建议份量折算营养素准确 | **已通过** | `nutrition_calculator_test.dart` + `app_ui_test.dart` |
| **营养计算引擎** | 缺失营养素（`null`）不自动写 0，份量安全回退并标注局限与「暂无数据」 | **已通过** | `test/domain/nutrition_calculator_test.dart` |
| **营养计算引擎** | 极端输入值安全夹紧与特殊人群保守参考模式 | **已通过** | `test/domain/nutrition_calculator_test.dart` |
| **数据与合规校验** | 20 种首批食材唯一性、数值边界、来源日期、图片文件存在与零禁用夸大词 | **已通过** | `test/data/seed_data_integrity_test.dart` |
| **数据与持久化** | SQLite 离线幂等初始化、中文/别名/英文搜索、分类筛选 | **已通过** | `test/data/sqlite_repositories_test.dart` |
| **数据与持久化** | 收藏与取消收藏持久化、随机历史严格保留最近 20 条 | **已通过** | `test/data/sqlite_repositories_test.dart` |
| **数据与持久化** | 模拟应用重启后个人资料/过敏原/排除项/收藏/历史完整恢复与一键清除 | **已通过** | `test/data/sqlite_repositories_test.dart` |
| **UI 与适配** | 离线启动引导、4 Tab 导航、连续点击「随机一个」、收藏抽签、详情页生熟切换 | **已通过** | `test/widget/app_ui_test.dart` |
| **UI 与适配** | 深色模式 + 小屏（375×667）+ 1.5x 系统字号缩放 + 减少动态效果零溢出 | **已通过** | `test/widget/app_ui_test.dart` |
| **真机与平台验收** | iOS 模拟器 / 真机编译、SafeArea、刘海屏、Home Indicator、飞行模式实测 | **未执行** | 需 macOS + Xcode 环境 |
| **真机与平台验收** | Android 模拟器 / 真机编译与离线实测 | **未执行** | 需安装 Android SDK / 连接真机 |
