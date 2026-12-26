# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2026-12-26
- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（**今后所有 AI Agent、Git、Flutter 与 Codemagic 操作均必须以此英文目录为准**）
- **当前阶段**：Phase 1–3、`T3.5-PUSH-01` 与 `T3.5-SIGN-01` 已完成；用户在 Codemagic 重跑 `ios-adhoc-manual` 时**签名凭据已通过**，但在 `Run Flutter static analysis` 步骤因云端 `flutter: stable` 版本高于本地 `3.47.9`（弃用 `package:flutter/material.dart` 等，产生 18 条 `info` 级 `deprecated_member_use`）中断。现已在本地将 `codemagic.yaml` 锁定为 `flutter: 3.47.9` 并通过全量校验与本地提交，待用户确认后推送至 `origin/main` 并重跑构建。

---

## 1. 环境与关键配置快照

| 配置项 | 当前值 | 备注 |
|---|---|---|
| 唯一本地开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | 纯英文路径，原旧中文目录 `C:\PycharmProjects\食品随机APP` 已确认彻底删除 |
| 本地 Flutter / Dart SDK | Flutter `3.47.9` (stable) / Dart `3.13.7` | SDK 位于 `D:\tools\flutter\bin` |
| Codemagic 环境 | `instance_type: mac_mini_m2`、`flutter: 3.47.9`、`xcode: latest`、`cocoapods: default` | 已从 `flutter: stable` 锁定为与本地一致的 `flutter: 3.47.9`，通过本地 YAML/分析/测试校验，待用户确认推送 |
| Git 分支与 Remote | 当前分支 `main`（已追踪 `origin/main`）；`origin` → `https://github.com/yinzhipeng123/fitness-food-randomizer.git` | 远端 `origin/main` 当前为 `a5370e2`（`T3.5-SIGN-01`）；本地新增 `flutter: 3.47.9` 锁定提交，待用户确认后推送 |
| 推送网络备注 | Windows 本机已开启系统代理 `127.0.0.1:10808`（未修改系统代理） | Git 默认不读取 WinINET 系统代理，执行推送时通过单命令 `-c http.proxy=http://127.0.0.1:10808` 连通 |
| App Display Name | `今天吃点啥` | `ios/Runner/Info.plist` |
| Bundle Identifier | `com.yinzhipeng.fitnessfood`（测试 Target：`com.yinzhipeng.fitnessfood.RunnerTests`） | 已与 Codemagic 中 `fitness_food_adhoc_profile` 对齐 |
| Version / Build Number | `1.0.0` / `1`（云端构建按 `BUILD_NUMBER` 自动递增，默认回退 `1`） | `pubspec.yaml` + `codemagic.yaml` |
| iOS Deployment Target | `15.0` | 兼容 Flutter 3.47.9、`sqflite_darwin`（≥12.0）、`shared_preferences_foundation`（≥13.0）及现代 Xcode |
| 支持设备与语言 | `TARGETED_DEVICE_FAMILY = "1,2"`（支持 iPhone 及 iPad）；默认简体中文（`zh_CN` / `zh-Hans`） | 已配置 `CFBundleLocalizations = [zh_CN, en]` 与 `ITSAppUsesNonExemptEncryption = false` |
| 签名与分发方式 | **Ad Hoc 内部真机测试**：手动工作流 `ios-adhoc-manual` 引用证书 `"测试证书"` + 描述文件 `fitness_food_adhoc_profile`；自动工作流 `ios-adhoc-release` 保持不变 | 不提交 App Store 审核；所有证书/私钥仅在 Codemagic 控制台管理，不入库 |

---

## 2. 近期关键任务记录

### 2.1 Codemagic `flutter: stable` 静态检查弃用提示修复（2026-12-26，本地已修复待确认推送）

- **问题现象**：`T3.5-SIGN-01`（`a5370e2`）推送后重跑 `ios-adhoc-manual`，签名凭据检查已顺利通过，但在 `Run Flutter static analysis` 阶段失败（18 条 `info` 级 `deprecated_member_use`：`package:flutter/material.dart`、`GlobalMaterialLocalizations`、`GlobalCupertinoLocalizations` 均提示 `deprecated after v3.47.0-0.0.pre`，建议使用 `package:material_ui` / `package:cupertino_ui`）。
- **根因**：`codemagic.yaml` 原先使用浮动通道 `flutter: stable`，Codemagic 拉取了高于本地 `3.47.9` 的新版 Flutter，而 `flutter analyze` 默认开启 `--fatal-infos`，将 `info` 级弃用提示视为失败。
- **已完成的修改与验证**：
  - 将 `codemagic.yaml` 中 `ios-adhoc-release` 与 `ios-adhoc-manual` 的 `flutter` 均锁定为精确版本 `3.47.9`（与本地 SDK release tag `3.47.9` / Dart `3.13.7` 一致）。
  - 在 `C:\PycharmProjects\fitness_food_randomizer` 重新通过 Dart `package:yaml` 校验、`flutter analyze`（`No issues found!`）与 `flutter test --reporter expanded`（19/19 通过），已创建本地 commit，待用户明确许可后推送至 `origin/main`。
  - **未执行项**：未推送至远端、未触发 Codemagic 云端构建、未执行真机验证。

### 2.2 任务 `T3.5-SIGN-01`（2026-12-26，已完成，`a5370e2`）

- **问题现象**：用户在 Codemagic 运行 `ios-adhoc-manual` 工作流失败，报错：
  `No code signing certificates with reference 'ios_distribution_cert' were found from code signing identities. Available options are: 测试证书.`
- **根因**：Codemagic 控制台中实际上传的 Apple Distribution 证书 Reference name 为 `测试证书`，而 `codemagic.yaml` 中 `ios-adhoc-manual` 仍写为初始占位引用名 `ios_distribution_cert`。
- **已完成的修改与验证**：
  - 仅修改 `codemagic.yaml` 中 `ios-adhoc-manual` 工作流的 `certificates` 项为 `"测试证书"`（并同步更新顶部方案 B 注释），保持 `fitness_food_adhoc_profile`、`ios-adhoc-release`、Bundle ID 与全部 Flutter 业务代码完全不变。
  - 在唯一工作目录 `C:\PycharmProjects\fitness_food_randomizer` 完成 `codemagic.yaml` 校验（UTF-8 无 BOM，Dart `package:yaml` 解析通过，签名引用与 `ios/Runner.xcodeproj/project.pbxproj` 中 `com.yinzhipeng.fitnessfood` 一致）。
  - 实测 `flutter analyze`（`No issues found!`，退出码 0）与 `flutter test --reporter expanded`（19/19 全部通过，退出码 0）。
  - 同步更新 `docs/tasks.md`、`docs/ACCEPTANCE.md` 与 `docs/AI_HANDOFF.md`，提交至本地 `main` 分支并普通推送至 `origin/main`，核对本地 `HEAD` 与远端 `origin/main` 完整 SHA 一致。
  - **未执行项**：本次未在本地编译 iOS、未触发 Codemagic 云端构建、未执行真机安装与验收。

### 2.3 任务 `T3.5-PUSH-01`（2026-12-24，已完成）

- **推送结果**：将本地分支安全统一为 `main` 并普通推送至 `origin/main`（`8b47005` → `3e34552`），远端与本地完全同步。
- **旧目录清理结果**：旧中文目录 `C:\PycharmProjects\食品随机APP` 已彻底删除不存在。

---

## 3. 已知问题与待处理状态

1. **`flutter: 3.47.9` 锁定提交待确认推送**：经用户确认后推送至 `origin/main`，随后由用户在 Codemagic 重跑 `ios-adhoc-manual` 验证后续 `flutter test`、SwiftPM 与 Xcode 签名打包 `.ipa` 流程。
2. **未来 Flutter 大版本迁移备忘**：比 `3.47.x` 更新的 Flutter 稳定版已开始将 `package:flutter/material.dart`、`GlobalMaterialLocalizations`、`GlobalCupertinoLocalizations` 标为弃用（迁移方向为 `package:material_ui` / `package:cupertino_ui`）。当前通过锁定 `flutter: 3.47.9` 保证 Phase 3.5 构建稳定；未来主动升级 Flutter SDK 时再统一完成迁移。
3. **OTA 二维码安装说明**：构建成功后应优先使用 Codemagic 官方构建页自带的 OTA 安装入口，切勿将原始私有 Artifact 下载地址直接生成静态二维码；若需自托管 OTA，须使用合规 HTTPS 托管 `.ipa` + `manifest.plist` 及 `itms-services://` 协议。

---

## 4. 下一步操作（待用户确认与执行）

1. 经用户明确确认后，将本次 `flutter: 3.47.9` 锁定修复推送至 `origin/main`。
2. 在 Codemagic 控制台针对 `main` 分支手动重新触发 **`ios-adhoc-manual`** 工作流，验证静态分析、测试、签名与 Ad Hoc `.ipa` 产出。
3. 构建成功后，通过 Codemagic 构建页安装入口（或合规 HTTPS OTA）在已注册 iPhone 上安装 `.ipa`，并逐项完成 `docs/ACCEPTANCE.md` 第 4 节的 12 项真机验收。
