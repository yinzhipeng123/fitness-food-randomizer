# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2026-12-24
- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（**今后所有 AI Agent、Git、Flutter 与 Codemagic 操作均必须以此英文目录为准**）
- **当前阶段**：Phase 1–3 与 Phase 3.5 仓库推送（任务 ID：`T3.5-PUSH-01`）已完成；最新代码已成功推送到 GitHub 私有仓库 `origin/main`，当前等待用户在 Apple Developer Portal 与 Codemagic 完成 Ad Hoc 签名集成配置后再由用户决定何时触发首次云端 IPA 构建。

---

## 1. 环境与关键配置快照

| 配置项 | 当前值 | 备注 |
|---|---|---|
| 唯一本地开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | 纯英文路径，彻底规避 Flutter CLI 中文路径 LSP Bug |
| 本地 Flutter / Dart SDK | Flutter `3.47.9` (stable) / Dart `3.13.7` | SDK 位于 `D:\tools\flutter\bin` |
| Codemagic 环境 | `instance_type: mac_mini_m2`、`flutter: stable`、`xcode: latest`、`cocoapods: default` | `codemagic.yaml` 已推送至 GitHub，尚未启动云端构建 |
| Git 分支与 Remote | 当前分支 `main`（已追踪 `origin/main`）；`origin` → `https://github.com/yinzhipeng123/fitness-food-randomizer.git` | 远端 `refs/heads/main` 已核验指向 `8b470051c4348a55134c2072249a38551f8e106d`（`8b47005`） |
| 推送网络备注 | Windows 本机已开启系统代理 `127.0.0.1:10808`（未修改系统代理） | Git 默认不读取 WinINET 系统代理，执行推送时通过单命令 `-c http.proxy=http://127.0.0.1:10808` 连通 |
| App Display Name | `今天吃点啥` | `ios/Runner/Info.plist` |
| Bundle Identifier | `com.yinzhipeng.fitnessfood`（测试 Target：`com.yinzhipeng.fitnessfood.RunnerTests`） | 需用户在 Apple Developer Portal 确认未被其他 App 占用 |
| Version / Build Number | `1.0.0` / `1`（云端构建按 `BUILD_NUMBER` 自动递增，默认回退 `1`） | `pubspec.yaml` + `codemagic.yaml` |
| iOS Deployment Target | `15.0` | 兼容 Flutter 3.47.9、`sqflite_darwin`（≥12.0）、`shared_preferences_foundation`（≥13.0）及现代 Xcode |
| 支持设备与语言 | `TARGETED_DEVICE_FAMILY = "1,2"`（支持 iPhone 及 iPad）；默认简体中文（`zh_CN` / `zh-Hans`） | 已配置 `CFBundleLocalizations = [zh_CN, en]` 与 `ITSAppUsesNonExemptEncryption = false` |
| 签名与分发方式 | **Ad Hoc 内部真机测试**（主工作流 `ios-adhoc-release` 自动签名；备用 `ios-adhoc-manual` 手动上传凭据） | 不提交 App Store 审核；所有证书/私钥仅在 Codemagic 控制台管理，不入库 |

---

## 2. 任务 `T3.5-PUSH-01` 执行记录（GitHub 推送与旧目录清理）

- **任务 ID**：`T3.5-PUSH-01`
- **推送结果**：**成功**
  - 推送前确认远端 `origin` 为空仓库，无分支分歧。
  - 将本地分支安全重命名为 `main`（`git branch -M main`），使用非强制普通推送 `git push -u origin main` 推送完整提交历史（`1f53da1` → `e06b2f6` → `8b47005`）。
  - 通过 `git ls-remote --heads origin` 核实远程 `refs/heads/main` 精确指向 `8b470051c4348a55134c2072249a38551f8e106d`。
- **旧中文目录清理结果**：**内部文件已全部清空，仅剩被当前会话占用的空壳目录**
  - 清理前核对确认旧目录 `C:\PycharmProjects\食品随机APP` 无未提交修改且独有文件数为 `0`。
  - 删除执行后，目录内所有文件与子目录均已彻底清空（剩余子项数 `0`）；仅因当前 IDE/Agent 会话工作目录句柄仍挂载在原路径上，Windows 拒绝移除最外层空文件夹本身。切换工作区到 `C:\PycharmProjects\fitness_food_randomizer` 后直接删除该空目录即可彻底清除。

---

## 3. 已知问题与待处理状态

1. **旧路径空外壳目录待随工作区切换移除**：`C:\PycharmProjects\食品随机APP` 内容已为 0，仅待关闭占用该路径的当前会话后移除空文件夹。
2. **本记录文档的本地提交尚未二次推送**：为严格保持任务要求的远端 `main` 指向 `8b47005`，`T3.5-PUSH-01` 完成后写入的 `docs/tasks.md` 与 `docs/AI_HANDOFF.md` 仅先做本地提交，后续可随下一次操作一并推送。
3. **尚未启动 Codemagic 云端构建**：按授权约束未触发 Codemagic 构建，也未提交 App Store 审核。
4. **SDK 版本匹配留意**：`pubspec.yaml` 当前声明 `sdk: ^3.13.7`（对应本地 Flutter `3.47.9`）。若 Codemagic 的 `flutter: stable` 镜像版本恰好落后于 `3.47.9`，需在 `codemagic.yaml` 将 `flutter: stable` 调整为 `flutter: 3.47.9`。
5. **Bundle ID 占用情况需云端核实**：需用户在 Apple Developer Portal 确认 `com.yinzhipeng.fitnessfood` 未与既有其他 App 冲突后再创建 App ID。
6. **OTA 二维码安装说明**：构建成功后应优先使用 Codemagic 官方构建页自带的 OTA 安装入口，切勿将原始私有 Artifact 下载地址直接生成静态二维码；若需自托管 OTA，须使用合规 HTTPS 托管 `.ipa` + `manifest.plist` 及 `itms-services://` 协议。

---

## 4. 下一步操作（待用户安排）

1. 将 IDE / AI 工具的当前工作区切换到唯一开发目录 `C:\PycharmProjects\fitness_food_randomizer`，并删除已清空的空文件夹 `C:\PycharmProjects\食品随机APP`。
2. 在 Apple Developer Portal 确认 `com.yinzhipeng.fitnessfood` 未被占用，创建 App ID、注册测试 iPhone 的 UDID，准备 iOS Distribution Certificate 与 Ad Hoc Provisioning Profile（或 App Store Connect API Key）。
3. 在 Codemagic 导入 `yinzhipeng123/fitness-food-randomizer` 私有仓库，完成签名集成配置（方案 A：配置名为 `codemagic_asc` 的 App Store Connect 集成；方案 B：上传名为 `ios_distribution_cert` 的 `.p12` 和 `fitness_food_adhoc_profile` 的 `.mobileprovision`），再按需触发首次构建。
4. 构建成功后通过 Codemagic 页面在已注册 iPhone 上安装 `.ipa`，按 `docs/ACCEPTANCE.md` 第 4 节逐项完成 12 项真机验收。
