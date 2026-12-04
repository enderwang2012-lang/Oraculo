# Oraculo App Store 宣传素材

主视觉为「好事将至」和真朱红 #AB3B3A。锁屏和主屏采用用户于 2026 年 12 月 2 日调整后的真实布局。App 与主屏小组件展示同一组短句及颜色。

## 文件与位置

| 文件 | 用途 | 像素 |
| --- | --- | --- |
| export/01-header-3840x1646.png | 产品页页头素材 | 3840 x 1646 |
| export/02-search-3840x2560.png | 搜索结果素材 | 3840 x 2560 |
| export/03-lock-screen-1206x2622.png | 第 1 张产品页截图 | 1206 x 2622 |
| export/04-home-screen-1206x2622.png | 第 2 张产品页截图 | 1206 x 2622 |
| export/05-change-phrase-1206x2622.png | 第 3 张产品页截图 | 1206 x 2622 |
| export/06-standby-2622x1206.png | 待机显示横版截图 | 2622 x 1206 |
| sources/standby-landscape.png | 待机显示原始画面，已转正方向 | 2622 x 1206 |

截图标题依次为「锁屏小组件」「主屏小组件」「长按换一句」「待机显示」。
页头文案为「好事将至」，搜索结果素材文案为「每日短句小组件」。
推广文本、产品描述和其他商店文案见 copy.zh-Hans.md，与 app-store/metadata/zh-Hans.json 保持一致。

## 画面来源

sources/ 下保存 iPhone 17 Pro、iOS 26.5 的原始模拟器截图。
锁屏、主屏和 App 画面已于 2026-12-04 重新采集，App 为 1.2.0 (8)，使用现有词库中的「好事将至」及现有色板中的「真朱」。锁屏截图包含新版 A 标志和最终行内排版。
待机显示沿用 2026-12-02 的 1.1.0 (7) 截图；该视图没有品牌标志，本次版本未改变其画面。
截图准备仅设置模拟器内的当日内容，没有更改线上词库或产品功能。

搜索素材使用原始屏幕上半部裁切；四张产品页截图使用完整屏幕。
手机外框属于排版。画面内的系统 UI、小组件和 App UI 均来自截图。
锁屏墙纸由系统颜色墙纸设置，主屏与其使用同一组合。
第三张截图展示长按操作所在的 App 页面。
第四张截图展示用户设置的待机显示：左侧日期，右侧 Oraculo 中英文短句。
待机画面保留系统实际呈现的黑底样式，没有把小组件背景改为红色。
sources/standby.png 是 simctl 记录的原始帧缓冲画面；standby-landscape.png 仅将其顺时针旋转 90 度。

## 本地校验

所有上传图均为 RGB PNG，嵌入 sRGB 色彩描述文件，不包含透明通道。
页头和搜索素材的文字及屏幕裁切位于官方艺术安全区域内。
review/ 保存总览、安全区域辅助图及尺寸校验清单；sources/captures.json 保存来源文件指纹。

参考：

- https://developer.apple.com/cn/app-store/asset-best-practices/
- https://developer.apple.com/cn/help/app-store-connect/reference/app-information/creative-assets-specifications

自定产品页面“宣传”的原有素材已获 Apple 批准，页面链接处于启用状态。2026-12-04 已将更新后的页头、搜索素材及四张截图上传至默认 1.2.0 产品页面和“宣传”新版，两项于当日 12:13（中国标准时间）首次提交。“宣传”新版现已获批，按页面配置自动替换原页面，公开链接保持不变。App 随后撤回构建 8，并于 13:35 使用构建 9 重新提交，当前显示“等待审核”。提交编号和验证记录见 `app-store/release-1.2.0.md`。
待机显示横图先作为补充素材；与竖图混排的实际展示效果也需在预览里检查。

## 重新导出

在仓库目录运行：

```sh
python3 app-store/promotional/2026-12-02/render_assets.py
```
