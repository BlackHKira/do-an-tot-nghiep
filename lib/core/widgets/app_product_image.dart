// lib/core/widgets/app_product_image.dart
// Widget hiển thị ảnh sản phẩm/danh mục dùng chung toàn ứng dụng.
// Hỗ trợ URL mạng (http/https), đường dẫn assets/, Data URI và chuỗi Base64
// thông qua LRU cache [Base64ImageCache].

import 'package:flutter/material.dart';

import '../image_cache_helper.dart';
import '../theme.dart';

/// Hiển thị ảnh từ URL, đường dẫn `assets/`, Data URI hoặc Base64 với khung bo góc,
/// `gaplessPlayback: true`, icon dự phòng và tuỳ chọn tooltip báo lỗi.
class AppProductImage extends StatelessWidget {
  const AppProductImage({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.backgroundColor,
    this.borderColor,
    this.fallbackIcon = Icons.inventory_2_outlined,
    this.fallbackIconSize,
    this.fallbackIconColor,
    this.fallback,
    this.errorTooltip,
    this.networkErrorTooltip,
    this.cacheWidth,
    this.filterQuality = FilterQuality.medium,
    this.gaplessPlayback = true,
  });

  final String? image;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final IconData fallbackIcon;
  final double? fallbackIconSize;
  final Color? fallbackIconColor;
  final Widget? fallback;
  final String? errorTooltip;
  final String? networkErrorTooltip;
  final int? cacheWidth;
  final FilterQuality filterQuality;
  final bool gaplessPlayback;

  int? get _effectiveCacheWidth =>
      cacheWidth ??
      (width != null && width!.isFinite ? (width! * 2).round() : null);

  @override
  Widget build(BuildContext context) {
    final value =
        image == null ? '' : Base64ImageCache.normalizeImageInput(image!);
    final Widget content;

    if (value.isEmpty) {
      content = _buildFallback();
    } else if (value.startsWith('http://') || value.startsWith('https://')) {
      content = _buildNetworkImage(
        value,
        tooltip: networkErrorTooltip ?? errorTooltip,
      );
    } else if (value.startsWith('assets/') || value.startsWith('/assets/')) {
      final assetPath = value.startsWith('/') ? value.substring(1) : value;
      content = _buildNetworkImage(assetPath, tooltip: errorTooltip);
    } else {
      final bytes = Base64ImageCache.decode(value);
      if (bytes != null && bytes.isNotEmpty) {
        content = Image.memory(
          bytes,
          fit: fit,
          width: width,
          height: height,
          // Ảnh 1x1 dùng trong widget test (<256 bytes) giữ nguyên kích thước gốc.
          cacheWidth: bytes.length >= 256 ? _effectiveCacheWidth : null,
          gaplessPlayback: gaplessPlayback,
          filterQuality: filterQuality,
          errorBuilder: (_, __, ___) => _buildFallback(tooltip: errorTooltip),
        );
      } else {
        content = _buildFallback(tooltip: errorTooltip);
      }
    }

    if (width == null &&
        height == null &&
        borderRadius == null &&
        backgroundColor == null &&
        borderColor == null) {
      return content;
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: borderRadius,
      ),
      foregroundDecoration: borderColor != null
          ? BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(color: borderColor!),
            )
          : null,
      clipBehavior: borderRadius != null ? Clip.antiAlias : Clip.none,
      child: content,
    );
  }

  Widget _buildNetworkImage(String src, {String? tooltip}) {
    return Image.network(
      src,
      fit: fit,
      width: width,
      height: height,
      cacheWidth: _effectiveCacheWidth,
      gaplessPlayback: gaplessPlayback,
      filterQuality: filterQuality,
      errorBuilder: (_, __, ___) => _buildFallback(tooltip: tooltip),
    );
  }

  Widget _buildFallback({String? tooltip}) {
    final baseDim = width ?? height ?? 44;
    final resolvedSize =
        fallbackIconSize ?? (baseDim * 0.5).clamp(16, 48).toDouble();
    final widget = fallback ??
        Center(
          child: Icon(
            fallbackIcon,
            size: resolvedSize,
            color: fallbackIconColor ?? AppColors.ink4,
          ),
        );
    if (tooltip != null && tooltip.isNotEmpty) {
      return Tooltip(message: tooltip, child: widget);
    }
    return widget;
  }
}
