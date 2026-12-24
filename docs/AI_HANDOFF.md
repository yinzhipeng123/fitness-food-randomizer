# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2026-12-24
- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（**今后所有 AI Agent、Git、Flutter 与 Codemagic 操作均必须以此英文目录为准**）
- **当前阶段**：Phase 1–3 已完成；**Phase 3.5（唯一英文开发路径收敛、iOS 配置、`codemagic.yaml` 与 `origin` 绑定）已完成并验证**，当前等待用户确认 `git push` 将最新提交推送到 GitHub 私有仓库，随后清理历史旧目录并触发首次 Codemagic 云端 IPA 构建。

---

## 1. 环境与关键配置快照

| 配置项 | 当前值 | 备注 |
|---|---|---|
| 唯一本地开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | 纯英文路径，彻底规避 Flutter CLI 中文路径 LSP Bug |
| 本地 Flutter / Dart SDK | Flutter `3.47.9` (stable) / Dart `3.13.7` | SDK 位于 `D:\tools\flutter\bin` |
| Codemagic 环境 | `instance_type: mac_mini_m2`、`flutter: stable`、`xcode: latest`、`cocoapods: default` | `codemagic.yaml` 已就绪并通过语法校验，尚未在云端实际构建 |
| Git 分支与 Remote | 本地 `master` 分支；`origin` → `https://github.com/yinzhipeng123/fitness-food-randomizer.git` | 已通过 `git ls-remote` 校验连通，当前远端为空仓库（待用户授权 `git push`） |
| App Display Name | `今天吃点啥` | `ios/Runner/Info.plist` |
| Bundle Identifier | `com.yinzhipeng.fitnessfood`（测试 Target：`com.yinzhipeng.fitnessfood.RunnerTests`） | 需用户在 Apple Developer Portal 确认未被其他 App 占用 |
| Version / Build Number | `1.0.0` / `1`（云端构建按 `BUILD_NUMBER` 自动递增，默认回退 `1`） | `pubspec.yaml` + `codemagic.yaml` |
| iOS Deployment Target | `15.0` | 兼容 Flutter 3.47.9、`sqflite_darwin`（≥12.0）、`shared_preferences_foundation`（≥13.0）及现代 Xcode |
| 支持设备与语言 | `TARGETED_DEVICE_FAMILY = "1,2"`（支持 iPhone 及 iPad）；默认简体中文（`zh_CN` / `zh-Hans`） | 已配置 `CFBundleLocalizations = [zh_CN, en]` 与 `ITSAppUsesNonExemptEncryption = false` |
| 签名与分发方式 | **Ad Hoc 内部真机测试**（主工作流 `ios-adhoc-release` 自动签名；备用 `ios-adhoc-manual` 手动上传凭据） | 不提交 App Store 审核；所有证书/私钥仅在 Codemagic 控制台管理，不入库 |

---

## 2. 本阶段已完成并验证项

1. **正式收敛唯一开发目录**：确认 `C:\PycharmProjects\fitness_food_randomizer` 为唯一有效开发目录，包含完整 Flutter 工程、完整 Git 历史、`codemagic.yaml` 与全套开发文档；全局清理文档与配置中对旧中文开发路径的引用。
2. **GitHub 远程仓库绑定与安全校验**：已将 `origin` 指向 `https://github.com/yinzhipeng123/fitness-food-randomizer.git`，验证本机 Git 凭据可连通且目标仓库为空；扫描全部受控文件确认无敏感签名文件入库。
3. **iOS 工程配置与素材**：
   - 更新 `ios/Runner.xcodeproj/project.pbxproj` 的 `PRODUCT_BUNDLE_IDENTIFIER`（Debug/Release/Profile + RunnerTests）与 `developmentRegion = "zh-Hans"`。
   - 更新 `ios/Runner/Info.plist` 默认简体中文、`CFBundleLocalizations` 与 `ITSAppUsesNonExemptEncryption = false`。
   - 生成全套 15 个无透明通道（RGB）iOS AppIcon PNG 及奶油白启动屏（`LaunchScreen.storyboard` 背景 `#FAF8F3` + `LaunchImage@1x/@2x/@3x`）。
4. **Codemagic CI 配置与安全加固**：
   - 创建根目录 `codemagic.yaml`，包含 `ios-adhoc-release`（App Store Connect API 自动 Ad Hoc 签名）与 `ios-adhoc-manual`（Code Signing Identities 手动 Ad Hoc 签名）。
   - 两个工作流均严格执行 `flutter pub get` → `flutter analyze` → `flutter test --reporter expanded` → `flutter build ios --config-only --release --no-codesign` → `xcode-project use-profiles --project ios/Runner.xcodeproj` → `flutter build ipa --release --export-options-plist=/Users/builder/export_options.plist`，并导出 `.ipa` 与 `/tmp/xcodebuild_logs/*.log`。
   - `.gitignore` 已屏蔽 `*.p12`、`*.p8`、`*.mobileprovision`、`*.cer`、`*.key`、`AuthKey_*.p8`、`export_options.plist`、`.env*`。
5. **本地验证结果（在 `C:\PycharmProjects\fitness_food_randomizer` 下实测）**：
   - `flutter analyze`：**No issues found!**（0 error / 0 warning / 0 info）。
   - `flutter test --reporter expanded`：**19 / 19 全部通过**。
   - `Info.plist` XML 与 `codemagic.yaml` 语法校验均通过。

---

## 3. 已知问题与待处理状态

1. **尚未执行 `git push`，历史旧目录暂缓清理**：严格遵守「未经明确确认不执行 `git push`」及「确认远程 GitHub 已保存最新代码前不删除旧目录」的安全要求，目前尚未推送至 GitHub，旧目录暂未删除；待用户确认执行 `git push` 并核实远端保存成功后即可安全删除旧目录。
2. **尚未执行 Codemagic 云端构建**：需推送代码并完成 Apple Developer Portal 与 Codemagic 签名配置后，方可进行真实 macOS Xcode 编译与 `.ipa` 产物验证。
3. **SDK 版本匹配留意**：`pubspec.yaml` 当前声明 `sdk: ^3.13.7`（对应本地 Flutter `3.47.9`）。若 Codemagic 的 `flutter: stable` 镜像版本恰好落后于 `3.47.9`，需在 `codemagic.yaml` 将 `flutter: stable` 调整为 `flutter: 3.47.9`。
4. **Bundle ID 占用情况需云端核实**：需用户在 Apple Developer Portal 确认 `com.yinzhipeng.fitnessfood` 未与既有其他 App 冲突后再创建 App ID。
5. **OTA 二维码安装说明**：构建成功后应优先使用 Codemagic 官方构建页自带的 OTA 安装入口，切勿将原始私有 Artifact 下载地址直接生成静态二维码；若需自托管 OTA，须使用合规 HTTPS 托管 `.ipa` + `manifest.plist` 及 `itms-services://` 协议。

---

## 4. 下一步操作（等待用户配合）

1. 用户确认允许执行 `git push`（将 `C:\PycharmProjects\fitness_food_randomizer` 推送到 `origin` 的 `main` 或 `master` 分支）；推送并核实远端保存成功后，即可安全删除已废弃的旧中文目录。
2. 用户在 Apple Developer Portal 确认 `com.yinzhipeng.fitnessfood` 未被占用，创建 App ID、注册测试 iPhone 的 UDID，准备 iOS Distribution Certificate 与 Ad Hoc Provisioning Profile（或 App Store Connect API Key）。
3. 用户在 Codemagic 导入 `yinzhipeng123/fitness-food-randomizer` 私有仓库，完成签名集成配置（方案 A：配置名为 `codemagic_asc` 的 App Store Connect 集成；方案 B：上传名为 `ios_distribution_cert` 的 `.p12` 和 `fitness_food_adhoc_profile` 的 `.mobileprovision`），触发首次构建。
4. 构建成功后通过 Codemagic 页面在已注册 iPhone 上安装 `.ipa`，按 `docs/ACCEPTANCE.md` 第 4 节逐项完成 12 项真机验收。
