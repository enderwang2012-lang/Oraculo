# A 版接入

## 资源分工

- AppIcon：默认浅色；深色版使用透明背景，由系统提供底色；另提供灰度着色版本。
- WidgetMark：A 标准版，主 App 与 Widget 扩展共用相同轮廓。
- WidgetMarkSmall：A 小尺寸版，供锁屏矩形使用。
- WidgetMarkInline：A 小尺寸版，供锁屏顶部一行文字使用，保持 22 x 22 pt 画布与原图案尺寸。
- ChargeMark：保留原版层叠印记，仅用于主界面底部长按交互，以原图颜色呈现。
- ShareQRCodeMark：截图分享二维码使用独立的 A 小尺寸深色版。
- public/assets/app-icon.png：网站使用 A 浅色图标。

主界面长按印记沿用原来的大小、位置、呼吸、蓄力与涟漪效果。锁屏矩形的 A 版标志使用 36 pt 方框，与文字间隔 8 pt，取消原资源的上移补偿。

锁屏顶部使用 `Label(entry.phraseText, image: "WidgetMarkInline")`，由系统对齐短句和左侧日期。标志保留 22 pt 轮廓，在像素内下移 1.1 pt 作光学补偿。去掉之前增加的 4 pt 顶部透明留白、文字基线补偿和资源 alignment-insets；这些处理在拼接 Text 的锁屏排版中无法稳定地调整整组位置。

2026-12-04 已在 iPhone 17 Pro / iOS 26.5 模拟器编译、安装并通过 `simctl io screenshot` 复核。最终实际画面保存在 `lock-inline-aligned-2026-12-04.png`，局部为 `lock-inline-aligned-detail-2026-12-04.png`。在 1206 x 2622 截图中，左侧日期、标志与短句可见底边均到 y=344（边界框下沿为 345），图案大小未缩放。此前 22 x 26 pt 画布的截图仅作历史过程记录。

## 导出与检查

```sh
python3 scripts/update_brand_assets.py
python3 scripts/update_brand_assets.py --check
python3 scripts/validate_lock_inline_widget.py
python3 scripts/validate_app_store_assets.py
```

原版 ChargeMark 独立保存，更新 A 版资源时不覆盖。导出脚本校验新标志与选定 SVG 的轮廓一致，并校验原版印记的 SHA-256。

2026-12-04 已重新采集 1.2.0 (8) 的锁屏、主屏和 App 画面，并重新导出宣传素材。待机视图未包含品牌标志且未发生变化，保留已批准的实际截图。签名归档与上传已完成，App Store Connect 已处理的构建图标确认使用新版 A。App 与“宣传”页面更新已于当日 12:13 提交，均等待审核；网站图标已线上回读并与仓库逐字节一致。提交编号及完整记录见 `app-store/release-1.2.0.md`。
