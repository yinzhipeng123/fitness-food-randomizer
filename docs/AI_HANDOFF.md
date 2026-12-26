# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2026-12-27
- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（**今后所有 AI Agent、Git、Flutter 与 Codemagic 操作均必须以此英文目录为准**）
- **当前阶段**：Phase 1–3、`T3.5-PUSH-01`、`T3.5-SIGN-01` 与 `flutter: 3.47.9` 锁定推送（`527c915`）均已完成；**`T3.6-IAP-01`（7 天完整免费试用 + 到期强制锁定 + 一次性购买永久解锁 Pro 系统）客户端代码、防绕过门禁、Debug 隔离测试面板、32 项自动化测试与文档已全部完成并本地提交**，暂未推送 GitHub（等待用户确认），且 App Store Connect 真实内购商品尚未创建。

---

## 1. 环境与关键配置快照

| 配置项 | 当前值 | 备注 |
|---|---|---|
| 唯一本地开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | 纯英文路径，原旧中文目录 `C:\PycharmProjects\食品随机APP` 已确认彻底删除 |
| 本地 Flutter / Dart SDK | Flutter `3.47.9` (stable) / Dart `3.13.7` | SDK 位于 `D:\tools\flutter\bin` |
| Codemagic 环境 | `instance_type: mac_mini_m2`、`flutter: 3.47.9`、`xcode: latest`、`cocoapods: default` | `codemagic.yaml` 与手动签名引用 `"测试证书"` / `fitness_food_adhoc_profile` 保持不变；`in_app_purchase_storekit 0.4.17+1` 原生支持 SwiftPM 与 iOS 15+ |
| Git 分支与 Remote | 当前分支 `main`（已追踪 `origin/main`）；`origin` → `https://github.com/yinzhipeng123/fitness-food-randomizer.git` | 远端 `origin/main` 当前为 `527c915`；本地新增 `T3.6-IAP-01` 提交，待用户确认后推送 |
| 推送网络备注 | Windows 本机已开启系统代理 `127.0.0.1:10808`（未修改系统代理） | Git 默认不读取 WinINET 系统代理，执行推送时通过单命令 `-c http.proxy=http://127.0.0.1:10808` 连通 |
| App Display Name | `今天吃点啥` | `ios/Runner/Info.plist` |
| Bundle Identifier | `com.yinzhipeng.fitnessfood`（测试 Target：`com.yinzhipeng.fitnessfood.RunnerTests`） | 已与 Codemagic 中 `fitness_food_adhoc_profile` 对齐 |
| Version / Build Number | `1.0.0` / `1`（云端构建按 `BUILD_NUMBER` 自动递增，默认回退 `1`） | `pubspec.yaml` + `codemagic.yaml` |
| iOS Deployment Target | `15.0` | 兼容 Flutter 3.47.9、`sqflite_darwin`（≥12.0）、`shared_preferences_foundation`（≥13.0）及现代 Xcode |
| 支持设备与语言 | `TARGETED_DEVICE_FAMILY = "1,2"`（支持 iPhone 及 iPad）；默认简体中文（`zh_CN` / `zh-Hans`） | 已配置 `CFBundleLocalizations = [zh_CN, en]` 与 `ITSAppUsesNonExemptEncryption = false` |
| 签名与分发方式 | **Ad Hoc 内部真机测试**：手动工作流 `ios-adhoc-manual` 引用证书 `"测试证书"` + 描述文件 `fitness_food_adhoc_profile`；自动工作流 `ios-adhoc-release` 保持不变 | 不提交 App Store 审核；所有证书/私钥仅在 Codemagic 控制台管理，不入库 |

---

## 2. 近期关键任务记录

### 2.1 任务 `T3.6-IAP-01`：7 天试用与一次性永久买断 Pro 系统（2026-12-27，客户端已完成并本地提交，待推送与 App Store Connect 配置）

- **核心能力**：
  - 接入官方 `in_app_purchase 3.3.2` + `in_app_purchase_storekit 0.4.17+1`（默认 StoreKit 2，支持 SwiftPM）。
  - 实现纯 Dart 状态机 `TrialEntitlementEngine`（`NOT_STARTED` / `TRIAL_ACTIVE` / `TRIAL_EXPIRED` / `PRO_UNLOCKED` / `ENTITLEMENT_CHECKING`），严格遵守 `已验证永久 Pro > 有效试用 > 试用到期` 优先级，支持退出重启、前后台切换、系统时钟回调防护（高水位 + 进程单调计时）、断网容错、购买取消/失败/恢复与 Apple 退款撤销。
  - 实现生产服务 `StoreKitPurchaseService`（商品 ID `com.yinzhipeng.fitnessfood.pro`，实时读取 StoreKit 价格绝不硬编码，支持 `SK2Transaction.currentEntitlements()` 核验与退款撤销检测）和隔离的 `MockPurchaseService`。
  - 实现根级不可绕过门禁（`WhatToEatApp` 通过 `MaterialApp.builder` 替换主 Navigator + `PopScope(canPop: false)` + 深层链接拦截）、首次启动试用页 `TrialWelcomePage`、首页非遮挡剩余试用天数条、到期全屏锁定页 `TrialExpiredPaywallPage`、隐私政策与购买说明页 `PrivacyAndPurchasePolicyPage` 及仅 Debug 构建可见且与正式权益完全隔离的 7 项测试面板 `DebugEntitlementSheet`。
  - 试用到期绝不删除 SQLite 收藏/历史或个人设置；清除本机个人数据亦绝不重置试用或 Pro 权益。
- **合规与边界说明**：详见 `docs/IAP_GUIDE.md` 与 `ADR-011`。已明确记录 Apple Guideline 3.1.1 披露要求、App Store Connect 多数账号无法配置 ¥0 非消耗型商品的现实限制，以及纯本地无账号离线试用无法绝对防卸载重装的客观边界。
- **本地验证结果**：
  - `flutter analyze`：`No issues found!`（退出码 0）。
  - `flutter test --reporter expanded`：**32 / 32 全部通过**（退出码 0，涵盖原 19 项 + 新增 13 项状态机/控制器/防绕过/Debug 隔离/小屏深色 1.5x 字号测试）。
- **未执行项**：未推送 GitHub（待确认）、未在 App Store Connect 创建 `com.yinzhipeng.fitnessfood.pro`、未启动 Codemagic 云端构建、未执行 iPhone 真机 Sandbox 购买验收。

### 2.2 Codemagic `flutter: 3.47.9` 锁定修复（2026-12-26，已完成并推送，`527c915`）

- 将 `codemagic.yaml` 两个工作流的 `flutter: stable` 锁定为 `3.47.9` 并普通推送至 `origin/main`（`a5370e2..527c915`），本地与远端 SHA 一致。

### 2.3 任务 `T3.5-SIGN-01`（2026-12-26，已完成，`a5370e2`）

- **问题现象**：用户在 Codemagic 运行 `ios-adhoc-manual` 工作流失败，报错：
  `No code signing certificates with reference 'ios_distribution_cert' were found from code signing identities. Available options are: 测试证书.`
- **根因**：Codemagic 控制台中实际上传的 Apple Distribution 证书 Reference name 为 `测试证书`，而 `codemagic.yaml` 中 `ios-adhoc-manual` 仍写为初始占位引用名 `ios_distribution_cert`。
- **已完成的修改与验证**：
  - 仅修改 `codemagic.yaml` 中 `ios-adhoc-manual` 工作流的 `certificates` 项为 `"测试证书"`（并同步更新顶部方案 B 注释），保持 `fitness_food_adhoc_profile`、`ios-adhoc-release`、Bundle ID 与全部 Flutter 业务代码完全不变。
  - 在唯一工作目录 `C:\PycharmProjects\fitness_food_randomizer` 完成 `codemagic.yaml` 校验（UTF-8 无 BOM，Dart `package:yaml` 解析通过，签名引用与 `ios/Runner.xcodeproj/project.pbxproj` 中 `com.yinzhipeng.fitnessfood` 一致）。
  - 实测 `flutter analyze`（`No issues found!`，退出码 0）与 `flutter test --reporter expanded`（19/19 全部通过，退出码 0）。
  - 同步更新 `docs/tasks.md`、`docs/ACCEPTANCE.md` 与 `docs/AI_HANDOFF.md`，提交至本地 `main` 分支并普通推送至 `origin/main`，核对本地 `HEAD` 与远端 `origin/main` 完整 SHA 一致。
  - **未执行项**：本次未在本地编译 iOS、未触发 Codemagic 云端构建、未执行真机安装与验收。

### 2.4 任务 `T3.5-PUSH-01`（2026-12-24，已完成）

- **推送结果**：将本地分支安全统一为 `main` 并普通推送至 `origin/main`（`8b47005` → `3e34552`），远端与本地完全同步。
- **旧目录清理结果**：旧中文目录 `C:\PycharmProjects\食品随机APP` 已彻底删除不存在。

---

## 3. 已知问题与待处理状态

1. **`T3.6-IAP-01` 本地提交待用户确认推送**：经确认后普通推送至 `origin/main`，随后可在 Codemagic 手动运行 `ios-adhoc-manual` 验证包含 `in_app_purchase_storekit` 的云端打包。
2. **App Store Connect 真实商品尚未创建**：`com.yinzhipeng.fitnessfood.pro` 尚未在 App Store Connect 配置完成，因此真实 StoreKit 购买暂不可用；客户端在未拉取到商品时会明确提示，不会硬编码 ¥1，也不会在 Release 中放行模拟解锁。
3. **纯本地试用的客观防破解边界**：纯本地、无账号、完全离线方案无法绝对防止用户卸载重装后重置试用；如需强化，可在上架后按 `docs/IAP_GUIDE.md` 叠加 iOS Keychain 与 StoreKit 2 `AppTransaction.shared.originalPurchaseDate`。
4. **未来 Flutter 大版本迁移备忘**：比 `3.47.x` 更新的 Flutter 稳定版已开始将 `package:flutter/material.dart`、`GlobalMaterialLocalizations`、`GlobalCupertinoLocalizations` 标为弃用（迁移方向为 `package:material_ui` / `package:cupertino_ui`）。当前通过锁定 `flutter: 3.47.9` 保证构建稳定。
5. **OTA 二维码安装说明**：构建成功后应优先使用 Codemagic 官方构建页自带的 OTA 安装入口，切勿将原始私有 Artifact 下载地址直接生成静态二维码。

---

## 4. 下一步操作（待用户确认与执行）

1. 确认是否将本次 `T3.6-IAP-01` 本地提交普通推送至 `origin/main`。
2. 按 `docs/IAP_GUIDE.md` 第 3 节在 App Store Connect 确认《付费 App 协议》并创建非消耗型商品 `com.yinzhipeng.fitnessfood.pro` 及沙盒测试账号。
3. 在 Codemagic 控制台手动运行 **`ios-adhoc-manual`** 工作流产出 `.ipa`，在已注册 iPhone 上安装并完成 12 项基础真机验收 + Sandbox 内购验收。
