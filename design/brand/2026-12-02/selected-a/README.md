# Oraculo 标志 A

2026-12-02，用户选择 A「柔线」作为后续方向。此包沿用已展示的 A 版轮廓，没有再次改变形状。

标准标志保留螺旋的方向和开口、自然的粗细变化以及收细末端。小尺寸版适当减少卷曲、加粗内端，供锁屏等较小位置使用。

## 素材

assets/ 中包含 16 个文件：

- mark.svg、mark-dark.svg、mark-light.svg：标准矢量标志。
- mark-small.svg、mark-small-dark.svg、mark-small-light.svg：小尺寸矢量标志。
- mark-dark-1024.png、mark-light-1024.png：标准透明 PNG。
- mark-small-dark@1x.png 等：24、48、72 像素的小尺寸透明 PNG，分别对应 24 pt 的 1x、2x、3x 导出。
- app-icon-dark-1024.png、app-icon-light-1024.png：深浅底色的 App 图标预览，1024 x 1024，RGB、不含透明通道，未预切圆角。

矢量文件的 viewBox 为 0 0 1000 1000；PNG 均嵌入 sRGB 色彩配置。深色标志为 #242828，浅色标志为 #FAFAF8，可根据背景替换填充颜色。

## 使用

标准版用于 App 图标、宣传素材及较大的展示位置。小尺寸版建议用于约 16-40 pt 的标志，实际接入后仍需在设备上核对清晰度与留白。

保留原比例缩放；背景与标志应有清晰对比。多种背景在 preview.png 中展示，图标底色仍为预览用色，没有确定固定品牌底色。

preview.png 中的小尺寸部分按实际像素绘制，需以 100% 比例查看；聊天预览可能缩小。图中的圆角仅模拟系统效果，导出的图标保持完整正方形。

validation.json 记录了导出尺寸、色彩模式、透明轮廓边界和 SHA-256。此包是本地素材，尚未接入 App、小组件或宣传页面。

## 重新导出

在 Oraculo 仓库根目录运行：

```sh
python3 design/brand/2026-12-02/render_logo_candidates.py
```
