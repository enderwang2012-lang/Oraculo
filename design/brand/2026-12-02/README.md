# Oraculo 标志精修候选

本轮保留现有螺旋的方向和开口，比较两种线条处理。以单色轮廓为基础，检查浅色、深色、蓝色、绿色、黄色和红色背景，不将品牌绑定到某一种底色。

## 当前选择

用户已选择 A「柔线」。selected-a/ 中整理了 A 的独立素材包；Oraculo-logo-A-2026-12-02.zip 包含标准与小尺寸 SVG、透明 PNG、App 图标预览、使用说明和校验记录。A 的轮廓沿用本轮对照图中的版本。

review/04-selected-a.png 是只展示 A 的汇总图。图标背景仍是预览用色，实际产品资源尚未替换。

## 两版方向

- A「柔线」：保留自然的粗细变化，外圈饱满，末端收细。更接近原标志的曲线性格。
- B「匀线」：减少线宽变化，轮廓更规整。适合偏几何的应用。

两版各有标准标志与小尺寸光学校正版。小尺寸版本适当减少卷曲、加粗内端，以保留内部空隙。

## 查看

- review/01-comparison.png：现版与两版候选、App 图标、实际像素尺寸。
- review/02-adaptability.png：多种背景上的单色效果、锁屏尺寸与横向署名。
- review/03-context.png：标志与短句组合的示意排版。
- review/validation.json：导出文件指纹、尺寸、透明通道及原资源未改动的校验记录。

## 导出文件

export/a/ 和 export/b/ 中分别包含：

- mark.svg：标准深色标志，1000 x 1000 viewBox。
- mark-dark.svg、mark-light.svg：深色、浅色矢量文件。
- mark-small.svg：小尺寸光学校正版。
- mark-dark-1024.png、mark-light-1024.png：带透明通道的标准标志。
- mark-small-dark@1x.png 等：24、48、72 像素的小尺寸标志。
- app-icon-dark-1024.png、app-icon-light-1024.png：1024 像素、不含透明通道的图标候选，未预切圆角。

图标背景是本轮比较使用的中性深浅色，不代表选定了固定品牌底色。
对照图中的圆角仅用于模拟系统展示，导出的 App 图标保持完整正方形。
实际像素对照需按 100% 比例查看；聊天中的预览可能被缩小。

本目录仅为可评审候选。原 App 图标、小组件资源、网站资源及 App Store Connect 素材均未替换。

## 重新导出

```sh
python3 design/brand/2026-12-02/render_logo_candidates.py
```
