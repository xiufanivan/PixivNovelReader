/// 根据控件显示尺寸与屏幕像素比计算图片解码尺寸。
///
/// 只指定一个方向，让解码器保持原图宽高比；宽高都指定会在解码时被拉伸。
class ImageDecodeSize {
  static const int defaultMaxExtent = 2048;

  static int? extent(
    double? logicalSize,
    double devicePixelRatio, {
    int maxExtent = defaultMaxExtent,
  }) {
    if (logicalSize == null || !logicalSize.isFinite || logicalSize <= 0) {
      return null;
    }
    final ratio = devicePixelRatio.isFinite && devicePixelRatio > 0
        ? devicePixelRatio
        : 1.0;
    final pixels = (logicalSize * ratio).ceil();
    if (pixels <= 0) return null;
    return pixels.clamp(1, maxExtent);
  }

  /// 优先按有限宽度解码；宽度为无穷/未设置时退回到有限高度。
  static ({int? width, int? height}) resolve({
    double? width,
    double? height,
    required double devicePixelRatio,
    int maxExtent = defaultMaxExtent,
  }) {
    final w = extent(width, devicePixelRatio, maxExtent: maxExtent);
    if (w != null) return (width: w, height: null);
    final h = extent(height, devicePixelRatio, maxExtent: maxExtent);
    return (width: null, height: h);
  }
}
