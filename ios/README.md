# Oraculo iOS

极简「每日一句」+ 主屏 / 锁屏小组件。语料来自 `starbucks_now_passphrases.csv`（`python3 scripts/embed_corpus.py` → `Shared/Resources/phrases.json`）。

## 环境

- **Xcode 26.5**，且须为完整 Xcode（非仅 Command Line Tools）
- **iOS 17.0+** 部署目标
- 可选：[XcodeGen](https://github.com/yonaskolb/XcodeGen)（`brew install xcodegen`），用于从 `project.yml` 再生工程

若 `xcodebuild` 报错，请切换开发者目录：

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

## 一键启动

在仓库根目录：

```bash
./scripts/bootstrap_ios.sh
```

或分步：

```bash
python3 scripts/starbucks_phrases_en.py
python3 scripts/embed_corpus.py
cd ios && xcodegen generate
open Oraculo.xcodeproj
```

在 Xcode 中：

1. 选中 **Oraculo** target → **Signing & Capabilities**，确认 `project.yml` 中配置的付费 **Team** 正确
2. 对 **OraculoWidget** 重复；确认 App Group `group.ai.oraculo.shared` 已启用
3. 运行 **Oraculo** scheme（模拟器或真机）

命令行编译（需完整 Xcode）：

```bash
cd ios
xcodebuild -project Oraculo.xcodeproj -scheme Oraculo \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

## 回归测试

核心隐私、节日边界、曝光去重和每日选色逻辑可通过独立 Swift Package 测试，
无需重新生成当前 Xcode 工程：

```bash
cd ios
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun swift test
```

截屏分享的导出、二维码识别和界面通知测试位于 `OraculoShareTests`：

```bash
xcodebuild -project Oraculo.xcodeproj -scheme Oraculo \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:OraculoShareTests \
  -only-testing:OraculoUITests/ScreenshotShareUITests test
```

相册写入测试需要模拟器已允许添加照片；未授权时会跳过该项。真机还需验收实际截屏通知、
首次保存的相册授权弹窗、拒绝后重试，以及系统截屏编辑器关闭后的预览时序。

主界面三指下滑也会打开同一张分享卡，不调用系统截屏、不自动保存图片。
手势仅在主界面活跃且没有分享预览或权限弹窗时启用，普通单指操作和底部长按换句继续可用。
开启 VoiceOver 时保留其系统三指手势，可在短句的自定操作中选择“生成分享卡”。
卡片从 90% 尺寸及下方 24 pt 淡入，以轻微弹性恢复到原尺寸，保存和关闭按钮随后淡入；
开启“减少动态效果”时，仅保留淡入。动画只用于屏幕预览，不改变导出 PNG。
自动化检查涵盖手势挂载、移除、回调到预览及单指操作；真实三指接触的识别手感需在 iPhone 上验收。

普通截屏分享在 Debug 和 Release 中均使用居中圆形放射码，使用本地
`ShareSunburstCode` 透明遮罩和 `ShareQRCodeMark` 着色，不调用在线生成服务。
2026-12-03 用户实测反馈：微信相机扫码和图片识别均可识别，苹果相机无法识别；
尚未单独确认识别后的下载页跳转，以及压缩转发后的兼容性。
标准 QR 渲染器保留为内部备用方案，其自动化识别测试不代表圆码的兼容性。
Debug 启动参数 `--preview-screenshot-share` 和 `--preview-sunburst-share`
均打开正常圆码分享预览。样张和验证说明位于 `output/screenshot-share-2026-12-03/`。

保存的 PNG 保留圆角透明通道。原图四个角的 alpha 为 0；接收端如果将透明区
铺在白底显示或扁平化，会出现白角。该现象不能仅凭显示结果判定为 PNG 格式错误。

## 工程结构

| 路径 | 说明 |
| --- | --- |
| `project.yml` | XcodeGen 定义（改后执行 `xcodegen generate`） |
| `Oraculo.xcodeproj` | 已生成的 Xcode 工程 |
| `Oraculo/` | 主 App SwiftUI |
| `OraculoWidget/` | Widget + 锁屏 |
| `Shared/` | 选句、配色、JSON（双 target 共享） |
| `OraculoCoreTests/` | 不依赖模拟器的核心 Swift 回归测试 |

## 更新语料

```bash
python3 scripts/starbucks_phrases_en.py
python3 scripts/embed_corpus.py
```

然后在 Xcode **Product → Clean Build Folder** 后重新运行。

## 行为说明

**小组件 / App Group（按日）**

- 键：本地时区 `yyyy-MM-dd`
- 句：`FNV-1a(dayKey) % 语料数`；色：`dayKey + "|color"`
- Timeline 在次日 0 点刷新

**App 主界面（每次进前台）**

- `OracleSessionModel.refreshOnOpen()`：随机句 + 色（尽量避免与当前重复）
- 背景 1.15s 叠化 + 文字淡出/淡入

详见 [docs/PRODUCT.md](../docs/PRODUCT.md)。

## 模拟器安装失败（IXErrorDomain / Invalid placeholder attributes）

多为 Widget 的 `Info.plist` 缺少 `NSExtension` → `com.apple.widgetkit-extension`。本仓库已在 `project.yml` 的 `OraculoWidget.info.properties` 中配置。若你改过工程，请：

```bash
cd ios && xcodegen generate
```

然后在 Xcode：**Product → Clean Build Folder** → **⌘R**。

## 后续可做

- [ ] 缩 Nippon 色板子集
- [ ] 内嵌 LXGW 文楷
- [ ] 锁屏 Circular 组件
- [ ] 完成签名 Archive 与 TestFlight 真机验收
