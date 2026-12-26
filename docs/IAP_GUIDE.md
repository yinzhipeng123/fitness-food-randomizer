# 苹果内购与 7 天试用接入指南（T3.6-IAP-01）— 今天吃点啥

- **关联任务 ID**：`T3.6-IAP-01`
- **最后更新**：2026-12-27
- **商业模式（已确定）**：7 天（连续 168 小时）完整免费试用 + 到期强制锁定 + 一次性购买永久解锁 Pro（非自动续费订阅、不强制注册账号、试用到期不删除本机历史与设置）。

---

## 1. Apple App Review Guideline 3.1.1 规则核查与潜在冲突说明

### 1.1 官方规则要求

Apple《App Store 审核指南》第 **3.1.1** 条明确允许非订阅类 App 提供限时免费试用后再一次性买断，并提出两项关键要求：

1. **试用前必须完整、透明披露**：在试用开始前，必须向用户清晰说明（a）试用时长、（b）试用结束后哪些内容或功能将无法继续访问、（c）后续解锁完整功能需要支付的费用。
2. **传统免费非消耗型商品约定**：指南文本中提到非订阅 App 可通过配置 Price Tier 0、命名遵循 `XX-day Trial` 的非消耗型 IAP 实现限时试用。

### 1.2 App Store Connect 的现实限制与 UX 冲突

1. **¥0 非消耗型商品在 App Store Connect 中通常不可用**：在 Apple 更新后的 900 价位体系中，大多数开发者账号在 App Store Connect 创建「非消耗型（Non-Consumable）」IAP 时，价格列表最低仅提供最低付费档位，**无法直接选择 ¥0 / $0 免费档位**（且需《付费 App 协议》完全生效后才能查看全部价格点）。
2. **首次启动弹出 ¥0 购买框与产品体验冲突**：即便某些旧配置可创建 ¥0 商品，首次启动就拉起 StoreKit 购买弹窗会要求 Face ID / Apple ID 认证，部分未绑定付款方式的 Apple ID 甚至会触发账单校验弹窗，与本产品「无需绑定付款方式、零门槛开始 7 天体验」的设计要求直接冲突。
3. **到期全屏锁定的审核注意点**：若 App 免费下载且试用到期后锁定全部核心功能，审核人员会重点核查：（a）首次试用页是否在点击开始前就明确告知到期会锁定以及后续买断价格；（b）锁定页是否醒目展示真实 StoreKit 价格、「恢复购买」按钮以及隐私政策/购买说明入口，且不会白屏或崩溃。

### 1.3 符合苹果规则且不改变商业模式的落地方案

**绝不擅自切换为自动续费订阅**，采用以下分层方案：

- **主方案（推荐，当前代码已按此实现）**：
  - 在 App Store Connect 仅创建 **1 个正式付费非消耗型商品**：`com.yinzhipeng.fitnessfood.pro`（永久解锁 Pro）。
  - 首次启动展示 `TrialWelcomePage`，在点击「开始 7 天免费体验」前完整披露 7 天时长（连续 168 小时）、到期锁定范围及从 App Store 实时读取的一次性买断价格（离线或未配置商品时如实提示以 App Store 实时价格为准，绝不硬编码 ¥1）。
  - 仅在用户点击「开始 7 天免费体验」后启动 168 小时倒计时，通过单调高水位时间戳与进程内单调计时抵御系统时间回调。
  - 到期后通过根路由隔离门禁全屏呈现 `TrialExpiredPaywallPage`，展示实时 App Store 价格、「永久解锁」「恢复购买」「隐私政策与购买说明」，并完整保留本机个人资料、收藏与随机历史。
- **可选备选方案（仅当 App Store Connect 明确允许 Tier 0 时启用）**：
  - 常量 `EntitlementConstants.optionalTrialProductId` 已预留 `com.yinzhipeng.fitnessfood.trial7d`；仅当你在 App Store Connect 核实该账号可创建 ¥0 非消耗型商品（命名 `7-day Trial`）时再决定是否绑定。
- **后续防卸载重装增强（无自建服务器，二期可选）**：
  - 诚实边界：**纯本地、无账号、完全离线存储无法绝对防止用户卸载重装后重新触发本地试用**。
  - 上架 App Store 后，若需在不增加后端服务器的前提下显著提高防重装能力，可叠加：（1）iOS Keychain 持久化试用起始时间（同设备卸载重装不丢失）；（2）iOS 16+ 原生 StoreKit 2 `AppTransaction.shared.originalPurchaseDate`（Apple 加密签名，记录该 Apple ID 首次下载 App 的时间，跨卸载重装与换机有效，可作为防重置辅助基准）。

---

## 2. 当前代码已实现与尚未完成的状态区分

### 已完成（本机验证通过）
- 官方 Flutter `in_app_purchase` (`3.3.2`) + `in_app_purchase_storekit` (`0.4.17+1`，默认 StoreKit 2，支持 SwiftPM) 已接入。
- 纯 Dart 状态机 `TrialEntitlementEngine`（`NOT_STARTED` / `TRIAL_ACTIVE` / `TRIAL_EXPIRED` / `PRO_UNLOCKED` / `ENTITLEMENT_CHECKING`，优先级 `已验证 Pro > 有效试用 > 试用到期`）。
- 生产服务 `StoreKitPurchaseService`：支持查询真实商品价格、发起非消耗型购买、监听 `purchaseStream`、自动调用 `completePurchase`、恢复购买，以及在 iOS 上通过 `SK2Transaction.currentEntitlements()` / `transactions()` 检测 Apple 退款与权益撤销。
- `SharedPrefsEntitlementStorageRepository`：与用户资料/历史键名隔离、带完整性校验、拒绝写入或加载 `debugSimulated` 模拟权益。
- 根级不可绕过门禁 `WhatToEatApp`（替换主 Navigator + `PopScope(canPop: false)` + 深层链接拦截 + 前后台切换即时校验）。
- 仅 Debug 构建可见且与正式权益完全隔离的 7 项模拟测试面板（Release 编译期 `kDebugMode` 彻底禁用）。

### 尚未完成（待你在 App Store Connect 与 iPhone 真机执行）
- **尚未**在 App Store Connect 中创建正式商品 `com.yinzhipeng.fitnessfood.pro`（因此当前真实 StoreKit 购买**尚未处于可用状态**，代码在未查到商品时会如实提示，绝不伪造价格或放行解锁）。
- **尚未**在 Apple Sandbox 账号与 iPhone 真机上完成端到端 StoreKit 购买、取消、恢复与退款撤销实测。
- **尚未**托管对外公开 HTTPS 隐私政策网页链接（App Store 提审元数据需要公开 URL；当前 App 内已内置完整离线《隐私政策与购买说明》页面）。

---

## 3. 下一步 App Store Connect 实操清单（供你按步操作）

1. **确认付费协议生效**
   - 登录 [App Store Connect](https://appstoreconnect.apple.com) → **商务（协议、税务和银行业务）**，确认 **付费 App 协议（Paid Apps Agreement）** 状态为「有效」，银行账户与税务信息无待处理项。
2. **确认 App ID 的 In-App Purchase 能力**
   - 在 Apple Developer Portal 确认 `com.yinzhipeng.fitnessfood` 已勾选 **In-App Purchase**（显式 App ID 默认启用，且无需修改 `.mobileprovision` 权限文件）。
3. **创建永久买断非消耗型商品（必选）**
   - 进入 App Store Connect → **我的 App** → **今天吃点啥** → **盈利 / App 内购买项目** → 点击 **+**。
   - 类型选择：**非消耗型（Non-Consumable）**。
   - 参考名称：`今天吃点啥 永久解锁 Pro`
   - 产品 ID（必须完全一致）：`com.yinzhipeng.fitnessfood.pro`
   - 价格表：自行选择你的正式一次性买断价格（代码会实时读取 StoreKit 价格，切勿写死价格）。
   - App Store 本地化信息（至少填写简体中文）：
     - 显示名称：`永久解锁 Pro`
     - 描述：`一次性购买永久解锁「今天吃点啥」全部健康食材随机推荐、食材库检索与个性化参考份量功能，非自动续费订阅。`
   - 审核信息：上传试用到期锁定页截图，并在审核备注中说明「本应用提供点击开始的 7 天免费体验，到期后需通过非消耗型内购一次性永久解锁，无自动续费」。
4. **核实 `com.yinzhipeng.fitnessfood.trial7d`（可选验证）**
   - 如你想确认账号是否支持 Guideline 3.1.1 的 ¥0 非消耗型商品，可检查定价列表是否存在 `¥0 / 免费` 档位；若无，直接维持当前主方案即可，**无需**创建 `trial7d` 商品。
5. **配置沙盒测试账号并在真机测试**
   - 在 App Store Connect → **用户和访问** → **沙盒（Sandbox）** 创建测试 Apple 账号。
   - 在 iPhone「设置 → App Store → 沙盒账户」登录后，使用 Ad Hoc / TestFlight 安装包验证：
     - 锁定页是否拉取到真实本地化价格；
     - 点击「永久解锁」→ 取消 → 仍锁定；
     - 完成沙盒购买 → 永久解锁且重启/断网仍保持 Pro；
     - 卸载重装后点击「恢复购买」→ 恢复 Pro；
     - 在沙盒/App Store Connect 测试退款撤销 → 回到锁定态。
6. **提审前注意**
   - 首次上架提交 App 版本审核时，务必在版本页的「App 内购买项目和订阅」区域勾选关联 `com.yinzhipeng.fitnessfood.pro`，与主包一并提交审核（未经你明确指令，AI 不会自动提交审核）。
