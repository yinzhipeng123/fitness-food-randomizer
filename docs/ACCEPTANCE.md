# 验收清单与测试状态 — 今天吃点啥

> 本文件严格区分「已完成并验证」「已配置但未验证」「尚未执行」的条目。禁止将「YAML 已创建」等同于「云端构建成功」，禁止在未配置 Secrets 或未实测的情况下声称已生成可安装 IPA 或通过真机验收。

## 1. 环境说明（核验日期：2026-12-28，任务 `T4.3-CI-01`）

- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（所有 AI Agent、Git、Flutter 与 CI 操作均以此目录为准）
- **开发机 OS**：Windows 11（无 macOS / Xcode，无 Android SDK）
- **Flutter / Dart SDK**：Flutter `3.47.9` (stable) / Dart `3.13.7`（位于 `D:\tools\flutter\bin`）
- **GitHub 仓库状态**：`https://github.com/yinzhipeng123/fitness-food-randomizer` — 已通过全历史安全审计，并已切换为 **`PUBLIC`**（经 `gh repo view` 与 GitHub REST API 双重确认 `private: false`）
- **本地自动化验证真实结果（英文工作副本，`T4.3-CI-01`）**：
  - `.github/workflows/ios-build.yml` 严格 YAML 语法与内嵌 Python 脚本校验：**已通过**（`YAML_VALID=true`、仅 `workflow_dispatch`、`macos-15`、Flutter `3.47.9`、3 段内嵌脚本均通过 `py_compile`、7 天保留期、`project.pbxproj` 精准单块匹配 dry-run 通过）
  - 全历史与工作区安全审计：**已通过**（10 次提交 506 个对象中 0 个证书/密钥/描述文件/Token/密码/UDID/Team ID，`.gitignore` 已进一步屏蔽 `*.ipa`/`ios/ExportOptions.plist`/`*.keychain-db`/`build_logs/`/`dist/`）
  - `flutter analyze`：**已通过**（`No issues found!`，退出码 0）
  - `flutter test --reporter expanded`：**已通过**（**47 / 47 全部通过**，退出码 0，纯离线运行）

## 2. GitHub Actions 云端编译、内购、食材库与营养引擎交付状态

| 项目 | 配置内容 | 当前状态 |
|---|---|---|
| 唯一英文开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | **已完成并验证** |
| GitHub 仓库公开与安全审计（`T4.3-CI-01`） | `yinzhipeng123/fitness-food-randomizer`（`PUBLIC`，全历史零敏感凭据） | **已完成并经 GitHub CLI & API 双重验证** |
| GitHub Actions iOS 工作流（`T4.3-CI-01`） | `.github/workflows/ios-build.yml`（标准 `macos-15`、仅 `workflow_dispatch`、Flutter `3.47.9`、原生证书/Keychain/Ad Hoc 签名与校验、7 天 Artifact）+ `docs/GITHUB_ACTIONS_GUIDE.md` | **已创建并通过本地 YAML/静态/单测校验；尚未配置 5 项 GitHub Secrets，尚未执行首次云端编译** |
| GitHub Actions 5 项签名 Secrets | `IOS_CERTIFICATE_BASE64`、`IOS_CERTIFICATE_PASSWORD`、`IOS_PROVISIONING_PROFILE_BASE64`、`KEYCHAIN_PASSWORD`、`APPLE_TEAM_ID` | **尚未配置（经 `gh secret list` 确认当前为空，待用户在 GitHub 仓库 Settings 中自行填入）** |
| 脱离 Codemagic 状态 | 完整 Ad Hoc 构建流程不再调用 Codemagic CLI 或依赖 Codemagic 构建机器 | **工作流层面已完全脱离；建议用户在 Codemagic 控制台停用旧自动 Webhook** |
| Apple 内购商品（`T3.6-IAP-01`） | 必选非消耗型：`com.yinzhipeng.fitnessfood.pro`（永久解锁 Pro）；可选：`com.yinzhipeng.fitnessfood.trial7d` | **客户端代码与 13 项模拟测试已通过；App Store Connect 真实商品尚未创建、Sandbox 真机购买未执行** |
| 食材库与 100/100 实拍图（`T4.1-FOOD-02`） | `assets/data/foods_v1.json`（`3.0.0-batch100`，100 种 USDA 核验单食材）+ 100 张商业合规 `560×420` 离线 WebP（0 占位依赖） | **已完成并推送（`251eed8`）** |
| 营养计算引擎统一重构（`T4.2-NUTRITION-01`） | `DailyNutritionTargets`（BMR/TDEE/热量范围/蛋白/脂肪/碳水）、`BiologicalSex`、精确保守保护、100 种食材动态份量与差异化文案 | **已完成并推送（`8b110cd`），47/47 本地自动化测试通过** |
| 首次 GitHub Actions IPA 产物与 iPhone 真机验收 | 待用户填入 5 项 Secrets 后手动点击 Actions → `Run workflow` 生成并下载 `.ipa` 安装至已注册 iPhone | **尚未执行（严禁在缺少 Secrets 时虚报已生成可安装 IPA）** |

## 3. 自动化功能与质量验收矩阵

| 类别 | 验收项 | 状态 | 实际验证方式 |
|---|---|---|---|
| **安全审计与仓库公开（`T4.3-CI-01`）** | 全历史 10 次提交零 `.p12`/`.p8`/`.mobileprovision`/`.key`/Token/密码/Team ID/UDID；仓库公开且 API 验证通过；`.gitignore` 屏蔽全部签名及 IPA 文件 | **已完成并验证** | Git 全对象扫描 + 正则全历史审计 + `gh repo view` & `gh api` |
| **GitHub Actions 工作流校验（`T4.3-CI-01`）** | 严格 YAML 语法有效、仅 `workflow_dispatch`、标准 `macos-15` Runner、Flutter `3.47.9`、内嵌 Python 脚本语法与 `project.pbxproj` dry-run 匹配、Artifact 保留 7 天、零 Secret 日志回显 | **已完成并验证** | Dart `package:yaml` 严格解析 + `py_compile` + `pbxproj` dry-run |
| **工程与静态检查** | 英文路径下 `flutter analyze` 零问题、纯 Dart 领域层零越界依赖 | **已完成并验证** | `flutter analyze` (`No issues found!`) |
| **营养计算引擎与精准保护（`T4.2-NUTRITION-01`）** | 三大目标动态切换、全身体参数联动、100 种食材动态份量与差异化文案、28 岁健康成年人猪里脊零误报、7 类特殊人群/未填性别精确保护、51 种多状态可逆换算、极端/`NaN`/缺失值安全兜底 | **已完成并验证** | `test/domain/nutrition_calculator_test.dart`、`test/widget/app_ui_test.dart` |
| **100 食材、100/100 版权图片与数据保护（`T4.1-FOOD-02`）** | 100 食材/8 分类配额、虾类/牛里脊/西兰花修正、100/100 商业合规 WebP 与 `DATA_SOURCES.md` 登记、50→100 与旧资料无损升级保留收藏/历史/时间戳 | **已完成并验证** | `test/data/seed_data_integrity_test.dart`、`test/data/sqlite_repositories_test.dart`、`test/widget/food_image_and_catalog_ui_test.dart` |
| **随机推荐算法、UI 适配与 7 天试用内购（`T3.6-IAP-01`）** | 50 次零连重、过敏/排除过滤、暗黑/375×667/1.5x 字号零溢出、试用状态机防绕过锁页与 Debug 隔离 | **已完成并验证** | `test/domain/food_randomizer_test.dart`、`test/domain/trial_entitlement_engine_test.dart`、`test/data/entitlement_controller_test.dart`、`test/widget/entitlement_ui_test.dart` |
| **首次 GitHub Actions 云端真编与 iPhone 真机验收** | 配置 5 项 Secrets → 手动触发 `Run workflow` → 下载 Ad Hoc IPA → iPhone 真机安装回归 100 食材/营养引擎/试用内购 | **尚未执行** | 待用户配置 Secrets 后手动触发 |

## 4. 首次 GitHub Actions 云端编译与真机回归验收清单（待执行）

- [ ] `[T4.3-CI-01]` 用户在 GitHub 仓库 Settings → Secrets and variables → Actions 配置全部 5 项签名 Secrets
- [ ] `[T4.3-CI-01]` 手动在 GitHub Actions 页面触发 `iOS Ad Hoc Release Build (T4.3-CI-01)`，确认标准 `macos-15` Runner 运行、零额外费用、测试全通过且导出签名验证通过的 Ad Hoc `.ipa`
- [ ] `[T4.3-CI-01]` 从 Actions 页面 `Artifacts` 下载 `ios-adhoc-ipa-v...` 并成功安装到已注册 UDID 的 iPhone
- [ ] `[T4.2-NUTRITION-01]` 真机验证 28 岁健康成年人打开「猪里脊」无保守/年龄误报，切换三大目标与性别/体重后每日目标、单次份量与文案实时联动
- [ ] `[T4.1-FOOD-02]` 真机验证 100 种食材与 100/100 离线实拍图显示及覆盖升级后收藏/历史保留
- [ ] `[T3.6-IAP-01]` 真机验证 7 天试用、到期锁定及 App Store Connect 真实商品 Sandbox 购买/恢复
