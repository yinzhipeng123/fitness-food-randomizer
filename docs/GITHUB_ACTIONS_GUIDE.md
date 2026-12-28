# GitHub Actions 免费 macOS 云端 iOS 编译指南 — 今天吃点啥（`T4.3-CI-01`）

> 关联任务：`T4.3-CI-01` ｜ 工作流文件：[`.github/workflows/ios-build.yml`](../.github/workflows/ios-build.yml)  
> 目标：利用 **Public 公开仓库 + GitHub 官方标准 `macos-15` Runner 免费额度**，在 Windows 11 开发环境下独立完成 iOS Ad Hoc `.ipa` 签名构建与下载，**完全脱离 Codemagic 付费编译**。

---

## 1. 工作流结构与费用保护红线

### 1.1 工作流执行流水线（17 步）

1. **检出代码**：`actions/checkout@v4`（最小权限 `contents: read`）。
2. **Secrets 快速校验**：编译前即检查 5 项必配 Secrets 是否齐全、Team ID 格式是否合规，缺项立即失败，绝不浪费 macOS 机器时间。
3. **选择兼容 Xcode 版本**：自动扫描 `macos-15` 预装的稳定版 Xcode（默认选最新稳定版，也可在手动触发时指定如 `16.4`）。
4. **安装并缓存 Flutter `3.47.9`**：使用官方开源 `subosito/flutter-action@v2`（启用 SDK + Pub 缓存）。
5. **缓存 iOS 依赖**：使用 `actions/cache@v4` 缓存 `~/.cocoapods`、`ios/Pods` 与 SwiftPM 缓存 `~/Library/Caches/org.swift.swiftpm`。
6. **解析版本号与短 SHA**：默认读取 `pubspec.yaml` 版本号（`1.0.0`）与 `GITHUB_RUN_NUMBER` 构建号，结合 7 位 Git SHA 生成产物命名。
7. **构建前质量门禁**：依次执行 `flutter pub get` → `flutter analyze` → `flutter test --reporter expanded`（全部通过才进入 iOS 编译）。
8. **iOS 依赖准备（SwiftPM / CocoaPods 兼容）**：执行 `flutter build ios --config-only --release --no-codesign`，如存在 `ios/Podfile` 则自动执行 `pod install`；当前项目使用 Flutter `3.47.9` SwiftPM 直接管理插件（`in_app_purchase_storekit`、`sqflite`、`shared_preferences`）。
9. **签名环境配置与 8 项安全校验**（全程使用 macOS 原生 `security`、`PlistBuddy`、`plutil`，零第三方签名 Action）：
   - 创建临时 Keychain（`build-signing.keychain-db`）并设为默认搜索链；
   - 导入 Apple Distribution `.p12` 证书并校验存在有效签名身份；
   - 解析 `.mobileprovision` 描述文件，校验 **Team ID 一致性**、**Bundle ID (`com.yinzhipeng.fitnessfood`) 一致性**、**非过期状态**、**`ProvisionedDevices` 数量 > 0（确认为 Ad Hoc 而非 App Store 描述文件）**、**`get-task-allow=false`** 及 **App Group / Entitlements 一致性**；
   - 将描述文件同时安装至 Xcode 15（`~/Library/MobileDevice/Provisioning Profiles/`）与 Xcode 16+（`~/Library/Developer/Xcode/UserData/Provisioning Profiles/`）目录。
10. **临时配置手动签名与生成 `ios/ExportOptions.plist`**：仅在临时工作副本中为 `Runner` Target 的 `Release` 配置注入手动签名（绝不污染 SwiftPM/CocoaPods 子目标，亦不提交回 Git），并动态生成 `method=ad-hoc`、`signingStyle=manual` 的 `ios/ExportOptions.plist`。
11. **官方构建命令导出 IPA**：执行 `flutter build ipa --release --build-name=... --build-number=... --export-options-plist=ios/ExportOptions.plist`。
12. **IPA 签名复核与命名**：校验生成的 `.ipa` 内含 `embedded.mobileprovision`、通过 `codesign --verify --deep --strict` 且 `CFBundleIdentifier == com.yinzhipeng.fitnessfood`，规范命名为 `what_to_eat_today-v<版本>+<构建号>-<短SHA>-adhoc.ipa`。
13. **Artifact 上传（保留 7 天）**：
    - IPA 产物：`ios-adhoc-ipa-v<版本>+<构建号>-<短SHA>`
    - 构建日志：`ios-build-logs-v<版本>+<构建号>-<短SHA>`（不含任何证书或密钥）
14. **强制清理（`if: always()`）**：无论构建成功或失败，均彻底删除临时 Keychain、`.p12`、`.mobileprovision` 与 `ios/ExportOptions.plist`。

### 1.2 费用保护措施（零额外费用）

- **公开仓库 + 标准 `macos-15` Runner**：GitHub 官方政策下，公开仓库使用标准 GitHub-hosted Runner（含 `macos-15`）免费且不消耗私有仓库分钟数配额。
- **严禁 Larger Runner**：禁止将 `runs-on` 改为 `macos-15-large` / `macos-15-xlarge` 等付费机型。
- **仅允许手动触发（`workflow_dispatch`）**：未配置 `push`、`pull_request` 或 `schedule` 定时任务，防止每次提交或死循环消耗资源。
- **超时与并发保护**：单次任务上限 `45` 分钟，同分支开启 `concurrency` 防重复并发。
- **短保留期控存储**：Artifact 统一 `retention-days: 7`，避免长期堆积超限。
- **彻底停用 Codemagic 建议**：请在 Codemagic 网页控制台进入应用设置（Webhooks / Triggers）关闭或移除 GitHub Webhook / 自动触发，防止向 GitHub `main` 推送时被 Codemagic 自动拉起计费构建。

---

## 2. 需要配置的 5 个 GitHub Actions Secrets

请前往 GitHub 仓库页面：**`Settings` → `Secrets and variables` → `Actions` → `New repository secret`**，依次添加以下 5 个 Secret：

| Secret 名称 | 必填 | 用途说明 | 格式示例（请填入你本机的真实值） |
|---|:---:|---|---|
| `IOS_CERTIFICATE_BASE64` | 是 | Apple Distribution `.p12` 证书的 Base64 编码字符串 | `MIIK...==`（纯 Base64，不含前后空格） |
| `IOS_CERTIFICATE_PASSWORD` | 是 | 导出 `.p12` 时设置的保护密码 | 你的 `.p12` 密码 |
| `IOS_PROVISIONING_PROFILE_BASE64` | 是 | 绑定 `com.yinzhipeng.fitnessfood` 与测试 iPhone UDID 的 Ad Hoc `.mobileprovision` Base64 字符串 | `MIIN...==`（纯 Base64） |
| `KEYCHAIN_PASSWORD` | 是 | 每次云端构建创建临时 macOS Keychain 的解锁密码（**自定义随机强密码即可**，与苹果账号密码无关） | 任意 16–32 位随机字母数字串 |
| `APPLE_TEAM_ID` | 是 | Apple Developer 账号的 10 位 Team ID | 10 位大写字母+数字（如 `A1B2C3D4E5`，可在 Apple Developer → Membership details 查看） |

> **最高安全红线**：
> - **严禁**把 `.p12`、`.mobileprovision`、私钥、密码或 Base64 文本发送给任何 AI 对话窗口。
> - **严禁**将任何证书、描述文件、密码或 `ios/ExportOptions.plist` 提交到 Git 仓库（`.gitignore` 已强制屏蔽）。

---

## 3. 在 Windows 11 获取证书与生成 Base64

### 情况 A：本机已保存先前上传到 Codemagic 的 `.p12` 与 `.mobileprovision`

在 Windows 11 PowerShell 中直接将本地文件转为单行 Base64 并复制到剪贴板（替换为你本机实际文件路径）：

```powershell
# 1. 将 .p12 转为 Base64 并复制到剪贴板（直接粘贴进 IOS_CERTIFICATE_BASE64）
[Convert]::ToBase64String([IO.File]::ReadAllBytes("D:\你的安全目录\distribution.p12")) | Set-Clipboard

# 2. 将 .mobileprovision 转为 Base64 并复制到剪贴板（直接粘贴进 IOS_PROVISIONING_PROFILE_BASE64）
[Convert]::ToBase64String([IO.File]::ReadAllBytes("D:\你的安全目录\fitness_food_adhoc.mobileprovision")) | Set-Clipboard
```

### 情况 B：原证书仅保存在 Codemagic 后台，本机没有 `.p12` 原件（纯 Windows 重新签发，无需 Mac）

Codemagic 控制台出于安全策略不允许重新下载已上传的 `.p12` 私钥。如果本机找不到原 `.p12`，可按以下步骤在 Windows 11 上直接用 OpenSSL（Git for Windows 自带，通常在 `C:\Program Files\Git\usr\bin\openssl.exe`）重新签发，**全程 5 分钟，不影响 App ID 与已注册 iPhone**：

1. **在本地非仓库目录（如 `D:\apple_signing_private`）生成私钥与 CSR**：
   ```powershell
   mkdir D:\apple_signing_private -Force
   cd D:\apple_signing_private
   & "C:\Program Files\Git\usr\bin\openssl.exe" genrsa -out ios_distribution.key 2048
   & "C:\Program Files\Git\usr\bin\openssl.exe" req -new -key ios_distribution.key -out ios_distribution.csr -subj "/CN=FitnessFood Distribution/C=CN"
   ```
2. **在 Apple Developer Portal 签发 Apple Distribution 证书**：
   - 登录 [Apple Developer → Certificates](https://developer.apple.com/account/resources/certificates/list) → 点 `+` → 选择 **Apple Distribution** → 上传 `ios_distribution.csr` → 下载得到的 `distribution.cer` 到 `D:\apple_signing_private\`。
3. **在 Windows 本地将 `.cer` + `.key` 合成为 `.p12`**（按提示输入并牢记 `.p12` 密码，作为 `IOS_CERTIFICATE_PASSWORD`）：
   ```powershell
   & "C:\Program Files\Git\usr\bin\openssl.exe" x509 -inform DER -in distribution.cer -out distribution.pem
   & "C:\Program Files\Git\usr\bin\openssl.exe" pkcs12 -export -legacy -inkey ios_distribution.key -in distribution.pem -out ios_distribution.p12 -name "FitnessFood Apple Distribution"
   ```
   > 提示：如果 `openssl` 报错不支持 `-legacy`（OpenSSL 1.1），去掉 `-legacy` 直接运行即可；OpenSSL 3.x 建议保留 `-legacy` 以确保 macOS `security import` 100% 兼容。
4. **更新并下载 Ad Hoc Provisioning Profile**：
   - 登录 [Apple Developer → Profiles](https://developer.apple.com/account/resources/profiles/list) → 编辑或新建 **Distribution → Ad Hoc** 描述文件 → App ID 选择 `com.yinzhipeng.fitnessfood` → 勾选刚刚新建的 **Apple Distribution 证书** → 勾选你本人测试 iPhone 的 **UDID** → 生成并下载 `.mobileprovision` 到 `D:\apple_signing_private\`。
5. **用情况 A 的 PowerShell 命令**将 `ios_distribution.p12` 和 `.mobileprovision` 转为 Base64，分别粘贴到 GitHub Secrets（连同 `IOS_CERTIFICATE_PASSWORD`、`KEYCHAIN_PASSWORD`、`APPLE_TEAM_ID`）。
6. 妥善保管 `D:\apple_signing_private`（切勿放入项目目录 `C:\PycharmProjects\fitness_food_randomizer`）。

---

## 4. 如何手动触发编译与下载 IPA

### 4.1 手动触发编译

1. 打开仓库：https://github.com/yinzhipeng123/fitness-food-randomizer
2. 点击顶部标签 **`Actions`**。
3. 在左侧工作流列表点击 **`iOS Ad Hoc Release Build (T4.3-CI-01)`**。
4. 点击右侧 **`Run workflow`** 按钮：
   - `Use workflow from` 保持 `Branch: main`；
   - `build_name`：留空则自动读取 `pubspec.yaml`（当前 `1.0.0`）；
   - `build_number`：留空则自动使用 GitHub 运行序号（递增）；
   - `xcode_version`：保持 `auto`（自动选择 `macos-15` 最新稳定 Xcode）。
5. 点击绿色 **`Run workflow`** 按钮开始云端编译（首次无缓存约 8–12 分钟，命中缓存后约 4–7 分钟）。

### 4.2 下载 IPA 与构建日志

1. 编译完成后（显示绿色对勾），点击该次运行记录进入详情页。
2. 向下滚动至页面底部的 **`Artifacts`** 区域，可见两个下载项（保留 7 天）：
   - **`ios-adhoc-ipa-v<版本>+<构建号>-<短SHA>`**：下载解压后即得到可安装文件 `what_to_eat_today-v<版本>+<构建号>-<短SHA>-adhoc.ipa`。
   - **`ios-build-logs-v<版本>+<构建号>-<短SHA>`**：包含工具链版本、`flutter analyze`、`flutter test`、Xcode 构建与 `codesign` 校验日志，方便排错。

### 4.3 安装 Ad Hoc IPA 到已注册 iPhone

- **前提**：该 iPhone 的 UDID 必须已包含在所上传的 Ad Hoc `.mobileprovision` 中。
- **Windows 本地 USB 安装**：可使用支持 Ad Hoc IPA 的本地安装工具（如 iTunes/Apple Devices 兼容工具、爱思助手、3uTools、Sideloadly 等，选择「直接安装已签名 IPA / 不重签」）将 `.ipa` 安装到连接电脑的 iPhone；若有 Mac 可用 Apple Configurator 或 Xcode Devices 直接拖入安装。

---

## 5. 常见错误及排查方案

| 错误信息 / 现象 | 原因 | 解决方法 |
|---|---|---|
| `Missing required GitHub Actions Secrets: ...` | 5 个 Secret 未配置完整或名称拼写不一致 | 检查 Settings → Secrets and variables → Actions 中 5 个名称是否完全一致 |
| `security: SecKeychainItemImport: MAC verification failed` | `IOS_CERTIFICATE_PASSWORD` 密码错误，或 OpenSSL 3.x 导出 `.p12` 时未加 `-legacy` | 核对 `.p12` 密码；若用 OpenSSL 3.x 重新导出，请加上 `-legacy` 参数 |
| `No valid Apple Distribution / iPhone Distribution identity found` | 上传的 `.p12` 是 Development 证书或缺少私钥（仅含 `.cer` 公钥） | 确保使用 **Apple Distribution** 证书且包含对应私钥（`.key`）导出的 `.p12` |
| `Provisioning Profile TeamIdentifier does not match Secret APPLE_TEAM_ID` | `APPLE_TEAM_ID` 填错或与描述文件不属于同一个苹果开发者账号 | 从 Apple Developer → Membership details 复制准确的 10 位 Team ID |
| `Provisioning Profile contains 0 ProvisionedDevices` / `get-task-allow=true` | 上传成了 App Store 发布描述文件或 Development 描述文件 | 必须使用 **Distribution → Ad Hoc** 描述文件并至少勾选 1 台测试 iPhone |
| `Provisioning Profile has expired` | 描述文件有效期（通常 1 年）已过或证书已吊销 | 在 Apple Developer Portal 重新生成并下载 Ad Hoc `.mobileprovision`，更新 `IOS_PROVISIONING_PROFILE_BASE64` |
| `Requested Xcode X.Y not found` | GitHub 更新了 `macos-15` 镜像，移除了旧版本 Xcode | 手动触发时将 `xcode_version` 留为 `auto`，查看日志中 `Available Xcode installations` 列表 |
| iPhone 提示「无法安装 App，因为无法验证其完整性」 | 手机 UDID 未注册到该 Ad Hoc 描述文件，或证书已被吊销 | 核对手机真实 UDID 并重新勾选生成 Ad Hoc 描述文件，更新 Secret 后重编 |

---

## 6. 如何修改 Flutter 与 Xcode 版本

- **修改 Flutter 版本**：
  1. 在 [`.github/workflows/ios-build.yml`](../.github/workflows/ios-build.yml) 中同步更新 `env.FLUTTER_VERSION` 与 `subosito/flutter-action@v2` 的 `with.flutter-version`（当前均固定为 `3.47.9`，与本地 Windows 开发机保持完全一致）。
  2. 先在本地执行 `flutter analyze` 与 `flutter test` 确认新版本无弃用或兼容问题后再推送。
- **修改 Xcode 版本**：
  - 临时测试新版本：手动点击 `Run workflow` 时直接填写 `xcode_version`（如 `16.4`），无需改代码。
  - 长期默认：保持 `xcode_version: "auto"` 会自动选择 `macos-15` 预装的最新稳定版 Xcode；如需长期锁定某个小版本，将 `.github/workflows/ios-build.yml` 中 `inputs.xcode_version.default` 改为对应版本号即可。
