# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2026-12-24
- **当前活跃工作目录（英文路径）**：`C:\PycharmProjects\fitness_food_randomizer`
- **原中文路径完整备份**：`C:\PycharmProjects\食品随机APP`（保留至 Phase 1–3 初始提交 `1f53da1`，未删除）
- **当前阶段**：Phase 1–3 已完成；**Phase 3.5（iOS 云端编译与内部真机测试本地配置）已完成并验证**，当前等待用户完成 GitHub 登录/推送确认、Apple Developer Portal 与 Codemagic 签名授权后触发首次云端 IPA 构建。

---

## 1. 环境与关键配置快照

| 配置项 | 当前值 | 备注 |
|---|---|---|
| 本地 Flutter / Dart SDK | Flutter `3.47.9` (stable) / Dart `3.13.7` | SDK 位于 `D:\tools\flutter\bin` |
| Codemagic 环境 | `instance_type: mac_mini_m2`、`flutter: stable`、`xcode: latest`、`cocoapods: default` | `codemagic.yaml` 已就绪，尚未在云端实际跑过构建 |
| Git 分支与 Remote | 本地 `master` 分支，尚未配置 `origin` | `gh` CLI `2.108.0` 已安装于 `C:\Program Files\GitHub CLI\gh.exe`，当前未登录 |
| 目标 GitHub 私有仓库 | `fitness-food-randomizer`（待创建） | 严格新建，绝不推送到「喝没喝」或「私语日记」 |
| App Display Name | `今天吃点啥` | `ios/Runner/Info.plist` |
| Bundle Identifier | `com.yinzhipeng.fitnessfood`（测试 Target：`com.yinzhipeng.fitnessfood.RunnerTests`） | 需用户在 Apple Developer Portal 确认未被占用 |
| Version / Build Number | `1.0.0` / `1`（云端构建按 `BUILD_NUMBER` 自动递增，默认回退 `1`） | `pubspec.yaml` + `codemagic.yaml` |
| iOS Deployment Target | `15.0` | 兼容 Flutter 3.47.9、`sqflite_darwin`（≥12.0）、`shared_preferences_foundation`（≥13.0）及现代 Xcode |
| 支持设备与语言 | `TARGETED_DEVICE_FAMILY = "1,2"`（支持 iPhone 及 iPad）；默认简体中文（`zh_CN` / `zh-Hans`） | 已配置 `CFBundleLocalizations = [zh_CN, en]` 与 `ITSAppUsesNonExemptEncryption = false` |
| 签名与分发方式 | **Ad Hoc 内部真机测试**（主工作流 `ios-adhoc-release` 自动签名；备用 `ios-adhoc-manual` 手动上传凭据） | 不提交 App Store 审核；所有证书/私钥仅在 Codemagic 控制台管理，不入库 |

---

## 2. 本阶段已完成并验证项

1. **英文路径工作副本**：在 `C:\PycharmProjects\fitness_food_randomizer` 完整复制仓库与 Git 历史，原 `C:\PycharmProjects\食品随机APP` 完好保留。
2. **iOS 工程配置**：
   - 更新 `ios/Runner.xcodeproj/project.pbxproj` 的 `PRODUCT_BUNDLE_IDENTIFIER`（Debug/Release/Profile + RunnerTests）与 `developmentRegion = "zh-Hans"`。
   - 更新 `ios/Runner/Info.plist` 默认简体中文、`CFBundleLocalizations` 与 `ITSAppUsesNonExemptEncryption = false`。
   - 生成全套 15 个无透明通道（RGB）iOS AppIcon PNG 及奶油白启动屏（`LaunchScreen.storyboard` 背景 `#FAF8F3` + `LaunchImage@1x/@2x/@3x`）。
3. **Codemagic CI 配置与安全加固**：
   - 创建根目录 `codemagic.yaml`，包含 `ios-adhoc-release`（App Store Connect API 自动 Ad Hoc 签名）与 `ios-adhoc-manual`（Code Signing Identities 手动 Ad Hoc 签名）。
   - 两个工作流均严格执行 `flutter pub get` → `flutter analyze` → `flutter test --reporter expanded` → `flutter build ios --config-only --release --no-codesign`（兼容 SwiftPM 与条件 CocoaPods）→ `xcode-project use-profiles --project ios/Runner.xcodeproj` → `flutter build ipa --release --export-options-plist=/Users/builder/export_options.plist`，并导出 `.ipa` 与 `/tmp/xcodebuild_logs/*.log`。
   - `.gitignore` 已加入 `*.p12`、`*.p8`、`*.mobileprovision`、`*.cer`、`*.key`、`AuthKey_*.p8`、`export_options.plist`、`.env*` 等防泄漏规则。
4. **英文路径本地验证**：
   - `flutter analyze`：**No issues found!**（0 error / 0 warning / 0 info，彻底解决中文路径 LSP 异常）。
   - `flutter test --reporter expanded`：**19 / 19 全部通过**。
   - `Info.plist` XML 与 `codemagic.yaml` 语法校验均通过。

---

## 3. 已知问题与风险提示

1. **尚未执行 Codemagic 云端构建**：在用户完成 GitHub 登录、创建私有仓库、确认 `git push` 及完成 Apple/Codemagic 签名配置前，`codemagic.yaml` 尚未经过真实 macOS Xcode 编译验证。
2. **SDK 版本匹配留意**：`pubspec.yaml` 当前声明 `sdk: ^3.13.7`（对应本地 Flutter `3.47.9`）。若 Codemagic 的 `flutter: stable` 镜像版本恰好落后于 `3.47.9`，需在 `codemagic.yaml` 将 `flutter: stable` 改为 `flutter: 3.47.9`（或更新镜像）。
3. **SwiftPM 插件集成**：Flutter `3.47.9` 默认启用 Swift Package Manager（`FlutterGeneratedPluginSwiftPackage`），`sqflite_darwin` 与 `shared_preferences_foundation` 均原生包含 `Package.swift`，项目目前无需 `ios/Podfile`；`codemagic.yaml` 已使用条件检查避免无 `Podfile` 时 `pod install` 报错。
4. **Bundle ID 占用情况需云端核实**：因本机未登录 GitHub 及 Apple Developer Portal，无法自动核实 `com.yinzhipeng.fitnessfood` 是否与用户既有 App 冲突，需用户在 Apple Developer Portal 确认后再创建 App ID。
5. **OTA 二维码安装说明**：Codemagic 构建完成后自带 Web 端安装二维码/链接（对 Ad Hoc 已注册 UDID 的 iPhone 有效）；不要把原始私有 Artifact 下载链接直接生成静态二维码，若需自托管 OTA 必须使用合法 HTTPS 托管 `.ipa` + `manifest.plist` 与 `itms-services://` 协议。

---

## 4. 下一步操作（等待用户配合）

1. 用户登录 GitHub CLI（`gh auth login`），确认创建私有仓库 `fitness-food-randomizer` 并允许执行 `git push`。
2. 用户在 Apple Developer Portal 确认 `com.yinzhipeng.fitnessfood` 未被占用，创建 App ID、注册测试 iPhone 的 UDID，准备 iOS Distribution Certificate 与 Ad Hoc Provisioning Profile（或创建 App Store Connect API Key）。
3. 用户在 Codemagic 导入 `fitness-food-randomizer` 私有仓库，完成签名集成配置（方案 A：配置名为 `codemagic_asc` 的 App Store Connect 集成；方案 B：上传名为 `ios_distribution_cert` 的 `.p12` 和 `fitness_food_adhoc_profile` 的 `.mobileprovision`），触发首次构建。
4. 构建成功后通过 Codemagic 页面在已注册 iPhone 上安装 `.ipa`，按 `docs/ACCEPTANCE.md` 第 4 节逐项完成 12 项真机验收。
