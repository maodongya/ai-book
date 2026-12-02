# AIBook iOS / iPad — TestFlight / App Store 打包与上传

工程已配置 **iPhone + iPad**（`TARGETED_DEVICE_FAMILY = 1,2`），版本 **1.0.0 (1)**，套装 ID **`com.mdy2010life.aibook.AI-BOOK`**，Team **`762PH5F88T`**，App Store Connect **Apple ID `6834988997`**（与 ASC 应用记录一致时用于核对）。

## TestFlight（推荐在 Xcode 完成首次上传）

1. 用 Xcode 打开 `AIBookIOS.xcodeproj`，**Signing** 选好 Team，Bundle ID **`com.mdy2010life.aibook.AI-BOOK`**。
2. 目标选 **Any iOS Device (arm64)** → **Product → Archive**。
3. Organizer 中选中归档 → **Distribute App** → **App Store Connect** → **Upload**。
4. 登录 [App Store Connect](https://appstoreconnect.apple.com/) → 应用 **Apple ID 6834988997** → **TestFlight**，等待处理完成后添加内测员。

命令行上传与下方脚本相同（Archive 成功后）：`./scripts/ios-release-appstore.sh` → 构建会上传到 ASC，随即进入 TestFlight 处理队列。

## 一键脚本

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
chmod +x scripts/ios-release-appstore.sh
./scripts/ios-release-appstore.sh
```

等价步骤：

1. **Archive** — Release，`generic/platform=iOS`
2. **Export + Upload** — `AIBookIOS/ExportOptions-AppStore.plist`（`destination = upload`）

产物目录：`build/AIBookIOS.xcarchive`、`build/AppStoreExport/`（若仅导出 IPA 可将 plist 里 `destination` 改为 `export`）。

## 上传前清单（Apple 后台）

| 项 | 说明 |
|----|------|
| [Apple Developer](https://developer.apple.com/account/) | 付费开发者计划；Identifiers 中注册 `com.mdy2010life.aibook.AI-BOOK` |
| [App Store Connect](https://appstoreconnect.apple.com/) | 应用 Apple ID **6834988997**，Bundle ID 与工程一致 |
| Xcode 账号 | **Settings → Accounts** 登录同一 Team，**Signing & Capabilities** 勾选 Automatic |
| 分发证书 | 首次上传时 Xcode 会自动创建 **Apple Distribution** 描述文件（需 `-allowProvisioningUpdates`） |
| 隐私政策 URL | 上架必填：`Sources/AIBookIOS/IOSPrivacyPolicy.swift` 中 `PrivacyPolicy.publicURL` 设为公开 HTTPS 链接 |
| 截图与元数据 | 6.7"、6.5"、iPad 等尺寸截图；麦克风/语音识别用途说明已在 Info.plist |

## 本机归档失败时常见原因

- **No profiles / no devices**：Team 未在 Xcode 登录，或 Bundle ID 未注册；用 Xcode 打开 `AIBookIOS.xcodeproj` 选对 Team 后 **Product → Archive** 一次。
- **仅 Apple Development 证书**：App Store 需要 **Apple Distribution**（Archive 时 Xcode 自动生成）。
- **构建号冲突**：再次上传前在工程或 App Store Connect 中递增 `CURRENT_PROJECT_VERSION`。

## 模拟器与真机

- 模拟器：`xcodebuild -scheme AIBookIOS -destination 'platform=iOS Simulator,name=iPhone 17' test`
- 真机调试：连接设备后在 Xcode 选设备 Run；**上传 App Store 不依赖真机**，但开发描述文件有时需至少注册一台设备。

## 当前工程信息

- 最低系统：**iOS 17.0**
- 显示名：**AIBook**
- 权限：麦克风、语音识别（本地听写口令）