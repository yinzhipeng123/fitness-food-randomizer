# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2026-12-28
- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（**今后所有 AI Agent、Git、Flutter 与 CI 操作均必须以此英文目录为准**）
- **当前阶段**：Phase 1–3、`T3.5-SIGN-01`、`527c915`、`T3.6-IAP-01`（`9a89074`）、`T4.1-FOOD-01`（`0fc1ce1`）、`T4.1-FOOD-02`（`251eed8`，100 食材 + 100/100 实拍 WebP）、`T4.2-NUTRITION-01`（`8b110cd`，营养计算引擎统一重构）均已完成并推送；**本次已完成任务 `T4.3-CI-01`（全仓库与全历史安全审计 + 仓库转为 Public 公开 + 新建 GitHub Actions 免费标准 `macos-15` 手动触发 iOS Ad Hoc 编译工作流 + 完整 Secrets/证书/排错文档）**，即将完成本地验证、提交与推送（不自动触发云端编译）。

---

## 1. 环境与关键配置快照

| 配置项 | 当前值 | 备注 |
|---|---|---|
| 唯一本地开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | 纯英文路径 |
| GitHub 仓库与可见性 | `https://github.com/yinzhipeng123/fitness-food-randomizer`（**`PUBLIC`**，分支 `main`） | 经全历史安全审计零敏感信息后公开，享受标准 Runner 免费计算额度 |
| 本地 Flutter / Dart SDK | Flutter `3.47.9` (stable) / Dart `3.13.7` | SDK 位于 `D:\tools\flutter\bin` |
| 主 iOS 云端编译方案 | `.github/workflows/ios-build.yml`（GitHub Actions，标准 `macos-15`、仅 `workflow_dispatch`、Flutter `3.47.9`、7 天 Artifact） | **完全脱离 Codemagic**；待用户配置 5 项 GitHub Secrets 后手动点击 `Run workflow` 即可编译下载 IPA |
| 历史 Codemagic 配置 | `codemagic.yaml` 仅保留归档，不再作为必需依赖 | 建议用户在 Codemagic 控制台停用自动 Webhook 以免产生费用 |
| App Display Name / Bundle ID | `今天吃点啥` / `com.yinzhipeng.fitnessfood`（iOS Deployment Target `15.0`） | 保持不变 |
| 当前活跃食材库与实拍图 | **100 种** USDA 官方核验单食材（`3.0.0-batch100`）/ 500 总规划（余 400 种 `pending_verification` 未导入）；真实实拍 WebP **100 / 100（100.0%）** | 离线食材总资产约 `3.14 MB` |
| 营养计算引擎（`T4.2-NUTRITION-01`） | 纯 Dart 统一引擎：`DailyNutritionTargets` + 100 种食材单餐预算动态份量 + `FoodGuidanceGenerator` + 精确 `ConservativeModeReason` | 详见 `docs/NUTRITION_RULES.md` 与 `ADR-014` |

---

## 2. 本次任务完成记录：`T4.3-CI-01`（2026-12-28）

### 2.1 第一阶段：仓库全历史安全审计与公开
- 扫描当前工作区及全部 10 次历史提交（506 个 Git 对象）：
  - **0** 个 `.p12`/`.p8`/`.mobileprovision`/`.cer`/`.key`/`.pem`/`.ipa`/`.jks`/`.keystore`/`.env` 文件曾在任何历史提交中出现。
  - **0** 处私钥头、GitHub Token、云 API Key、Apple `.p8` Key ID、密码赋值、Apple Team ID 或测试机 UDID。
  - 仅存在普通开源仓库常见的非机密元数据：Git 提交作者邮箱（仅在 commit header，零代码文件包含）、公开 Bundle ID（`com.yinzhipeng.fitnessfood`）与本地开发路径说明，无需轮换凭据。
- 加固 `.gitignore` 新增屏蔽 `*.ipa`、`ExportOptions.plist`、`ios/ExportOptions.plist`、`*.keychain-db`、`build_logs/` 与 `dist/`。
- 已执行 `gh repo edit yinzhipeng123/fitness-food-randomizer --visibility public` 并经 `gh repo view` 与 GitHub REST API 双重核验为 `PUBLIC`（`isPrivate: false`）。

### 2.2 第二至六阶段：`.github/workflows/ios-build.yml` 与费用保护
- 仅启用 `workflow_dispatch` 手动触发（无 `push` / `pull_request` / `schedule`），最小权限 `contents: read`，超时 `45` 分钟，同分支防并发。
- 严格使用公开仓库免费标准 `macos-15` Runner（零 Larger Runner、零第三方收费 Action 或构建服务）。
- 固定 Flutter `3.47.9`，自动选择 `macos-15` 最新稳定 Xcode（支持手动输入覆盖），启用 Flutter SDK / Pub / CocoaPods / SwiftPM 缓存。
- 构建前强制执行 `flutter pub get` → `flutter analyze` → `flutter test --reporter expanded`。
- 原生实现无第三方依赖的 Apple Ad Hoc 签名链：临时 Keychain、`.p12` 导入与身份验证、`.mobileprovision` 双向路径安装（兼容 Xcode 15 & Xcode 16+）、Team ID / Bundle ID / Ad Hoc 设备数 / Entitlements / 过期校验、仅在临时工作副本为 `Runner` Release Target 注入手动签名并动态生成 `ios/ExportOptions.plist`、`flutter build ipa --release` 导出、`codesign --verify --deep --strict` 校验、按 `what_to_eat_today-v<版本>+<构建号>-<短SHA>-adhoc.ipa` 命名上传 7 天保留期 IPA 与构建日志 Artifact，以及 `if: always()` 强制销毁临时 Keychain 与签名文件。
- 已新增完整操作文档 [`docs/GITHUB_ACTIONS_GUIDE.md`](GITHUB_ACTIONS_GUIDE.md)（含 5 项 Secrets 清单、Windows 11 Base64 命令、无 Mac 时用 OpenSSL 重新签发 `.p12` 指南、手动触发/下载/安装步骤与常见排错表）及 `ADR-015`。

---

## 3. 历史已完成里程碑索引

- **`T4.2-NUTRITION-01`（`8b110cd`）**：营养计算引擎全量审计与目标驱动重构（BMR/TDEE/P·F·C、100 食材动态份量与差异化文案、精确保守模式修复）。
- **`T4.1-FOOD-02`（`251eed8`）**：扩容 50 → 100 种 USDA 官方核验食材，100/100 商业合规离线 WebP 全覆盖。
- **`T4.1-FOOD-01`（`0fc1ce1`）**：500 种食材总清单、20→50 扩库与首批实拍 WebP 体系。
- **`T3.6-IAP-01`（`9a89074`）**：7 天试用与一次性买断永久 Pro 客户端架构。

---

## 4. 尚未完成的事项

1. **配置 5 项 GitHub Actions Secrets（当前为空）**：需用户在 GitHub 仓库 Settings → Secrets and variables → Actions 手动配置 `IOS_CERTIFICATE_BASE64`、`IOS_CERTIFICATE_PASSWORD`、`IOS_PROVISIONING_PROFILE_BASE64`、`KEYCHAIN_PASSWORD`、`APPLE_TEAM_ID`（严禁把证书或密码发给 AI）。
2. **首次 GitHub Actions 云端编译与 iPhone 真机验收未执行**：本任务按要求不自动启动云端构建；待用户配置完 5 项 Secrets 后在 GitHub Actions 页面手动点击 `Run workflow` 生成首份 `.ipa` 并安装到测试 iPhone 验收。
3. **停用 Codemagic 自动 Webhook（建议）**：在 Codemagic 控制台关闭旧自动触发，确保不再产生任何计费构建。
4. **App Store Connect 商品配置（`T3.6-IAP-01`）与阶段 C 剩余 400 种食材**：待后续按计划推进。
