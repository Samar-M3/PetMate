import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/chat_entities.dart';
import '../providers/chat_provider.dart';

/// Computes bounded display dimensions for a single media item while
/// preserving its natural aspect ratio. Returns null if natural dimensions
/// are unavailable.
Size? computeSingleMediaDisplaySize({
  required int width,
  required int height,
  required double maxWidth,
  required double maxHeight,
}) {
  if (width <= 0 || height <= 0 || maxWidth <= 0 || maxHeight <= 0) {
    return null;
  }

  final aspectRatio = width / height;
  double targetWidth = maxWidth;
  double targetHeight = targetWidth / aspectRatio;

  if (targetHeight > maxHeight) {
    targetHeight = maxHeight;
    targetWidth = targetHeight * aspectRatio;
  }

  return Size(targetWidth, targetHeight);
}

/// Displays media items in a grid layout within a chat bubble.
/// 1 item = aspect-ratio-preserving bounded frame, 2 = side by side, 3+ = grid with "+N" overlay.
class ChatMediaGrid extends ConsumerWidget {
  final List<MediaItem> items;
  final String conversationId;
  final void Function(int index)? onTap;
  final double maxWidth;

  const ChatMediaGrid({
    super.key,
    required this.items,
    required this.conversationId,
    this.onTap,
    this.maxWidth = 260,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return const SizedBox.shrink();

    final screenSize = MediaQuery.sizeOf(context);
    final effectiveMaxWidth = math.min(maxWidth, screenSize.width * 0.72);
    final effectiveMaxHeight = (screenSize.height * 0.42).clamp(220.0, 360.0);

    final displayCount = items.length > 4 ? 4 : items.length;
    final extraCount = items.length - 4;

    if (items.length == 1) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: _buildSingleMediaTile(
          effectiveMaxWidth: effectiveMaxWidth,
          effectiveMaxHeight: effectiveMaxHeight,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: effectiveMaxWidth,
        child: _buildGrid(displayCount, extraCount),
      ),
    );
  }

  Widget _buildSingleMediaTile({
    required double effectiveMaxWidth,
    required double effectiveMaxHeight,
  }) {
    final item = items[0];
    final targetSize = computeSingleMediaDisplaySize(
      width: item.width,
      height: item.height,
      maxWidth: effectiveMaxWidth,
      maxHeight: effectiveMaxHeight,
    );

    return GestureDetector(
      onTap: () => onTap?.call(0),
      child: _MediaTileContent(
        item: item,
        conversationId: conversationId,
        targetSize: targetSize,
        maxWidth: effectiveMaxWidth,
        maxHeight: effectiveMaxHeight,
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildGrid(int displayCount, int extraCount) {
    if (items.length == 2) {
      return Row(
        children: [
          Expanded(child: _buildMediaTile(0, height: 160)),
          const SizedBox(width: 2),
          Expanded(child: _buildMediaTile(1, height: 160)),
        ],
      );
    }

    // 3 or more: 2x2 grid style
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: _buildMediaTile(0, height: 120)),
            const SizedBox(width: 2),
            Expanded(child: _buildMediaTile(1, height: 120)),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(child: _buildMediaTile(2, height: 120)),
            if (displayCount >= 4) ...[
              const SizedBox(width: 2),
              Expanded(
                child: Stack(
                  children: [
                    _buildMediaTile(3, height: 120),
                    if (extraCount > 0)
                      Positioned.fill(
                        child: GestureDetector(
                          onTap: () => onTap?.call(3),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.5),
                            ),
                            child: Center(
                              child: Text(
                                '+$extraCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildMediaTile(int index, {double? height}) {
    if (index >= items.length) return const SizedBox.shrink();

    final item = items[index];
    return GestureDetector(
      onTap: () => onTap?.call(index),
      child: _MediaTileContent(
        item: item,
        conversationId: conversationId,
        height: height,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _MediaTileContent extends ConsumerStatefulWidget {
  final MediaItem item;
  final String conversationId;
  final double? height;
  final Size? targetSize;
  final double? maxWidth;
  final double? maxHeight;
  final BoxFit fit;

  const _MediaTileContent({
    required this.item,
    required this.conversationId,
    this.height,
    this.targetSize,
    this.maxWidth,
    this.maxHeight,
    this.fit = BoxFit.cover,
  });

  @override
  ConsumerState<_MediaTileContent> createState() => _MediaTileContentState();
}

class _MediaTileContentState extends ConsumerState<_MediaTileContent> {
  String? _thumbnailUrl;
  bool _loading = true;
  bool _hasError = false;
  int _retryAttempt = 0;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant _MediaTileContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.publicId != widget.item.publicId ||
        oldWidget.item.url != widget.item.url ||
        oldWidget.conversationId != widget.conversationId) {
      _loadThumbnail();
    }
  }

  Future<void> _loadThumbnail() async {
    // Prefer permanent HTTPS URL persisted on the MediaItem for images
    if (widget.item.isImage && widget.item.hasValidRemoteUrl) {
      if (mounted) {
        setState(() {
          _thumbnailUrl = widget.item.url!.trim();
          _loading = false;
          _hasError = false;
        });
      }
      return;
    }

    final publicId = widget.item.isVideo
        ? widget.item.thumbnailPublicId ?? widget.item.publicId
        : widget.item.publicId;

    if (publicId.isEmpty) {
      if (mounted) {
        setState(() {
          _loading = false;
          _hasError = true;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _loading = true;
        _hasError = false;
      });
    }

    try {
      final cache = ref.read(mediaUrlCacheProvider.notifier);
      final url = await cache.getUrl(
        widget.conversationId,
        publicId,
        kind: widget.item.kind,
        isThumbnail: true,
      );
      if (mounted) {
        setState(() {
          _thumbnailUrl = url;
          _loading = false;
          _hasError = url == null || url.isEmpty;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _hasError = true;
        });
      }
    }
  }

  Future<void> _retry() async {
    final currentUrl = _thumbnailUrl;
    if (currentUrl != null && currentUrl.isNotEmpty) {
      await CachedNetworkImage.evictFromCache(currentUrl);
    }
    if (mounted) {
      setState(() {
        _retryAttempt++;
      });
    }
    await _loadThumbnail();
  }

  Widget _buildLoadingPlaceholder() {
    return Container(
      color: AppColors.inputFill,
      constraints: widget.targetSize == null && widget.height == null
          ? BoxConstraints(
              minWidth: 160,
              minHeight: 160,
              maxWidth: widget.maxWidth ?? 260,
              maxHeight: widget.maxHeight ?? 260,
            )
          : null,
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorPlaceholder() {
    return GestureDetector(
      onTap: _retry,
      child: Container(
        color: AppColors.inputFill,
        padding: const EdgeInsets.all(12),
        constraints: widget.targetSize == null && widget.height == null
            ? BoxConstraints(
                minWidth: 160,
                minHeight: 120,
                maxWidth: widget.maxWidth ?? 260,
                maxHeight: widget.maxHeight ?? 260,
              )
            : null,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.broken_image_outlined,
                color: AppColors.textMuted,
                size: 28,
              ),
              const SizedBox(height: 6),
              const Text(
                'Failed to load',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.refresh_rounded,
                      size: 13,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Retry',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final int? memCacheWidth = widget.targetSize != null
        ? (widget.targetSize!.width * dpr).round()
        : (widget.maxWidth != null ? (widget.maxWidth! * dpr).round() : null);

    Widget content;

    if (_loading) {
      content = _buildLoadingPlaceholder();
    } else if (_hasError || _thumbnailUrl == null || _thumbnailUrl!.isEmpty) {
      content = _buildErrorPlaceholder();
    } else {
      content = CachedNetworkImage(
        key: ValueKey('${_thumbnailUrl!}_$_retryAttempt'),
        imageUrl: _thumbnailUrl!,
        fit: widget.fit,
        memCacheWidth: memCacheWidth,
        placeholder: (context, url) => _buildLoadingPlaceholder(),
        errorWidget: (context, url, error) {
          if (kDebugMode) {
            debugPrint('[ChatMediaGrid] Failed to load image ($url): $error');
          }
          return _buildErrorPlaceholder();
        },
      );
    }

    // Video overlay
    if (widget.item.isVideo) {
      content = Stack(
        fit: StackFit.passthrough,
        children: [
          content,
          Positioned.fill(
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
          if (widget.item.durationSeconds != null)
            Positioned(
              bottom: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _formatDuration(widget.item.durationSeconds!),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    if (widget.targetSize != null) {
      return SizedBox(
        width: widget.targetSize!.width,
        height: widget.targetSize!.height,
        child: content,
      );
    }

    if (widget.height != null) {
      return SizedBox(height: widget.height, child: content);
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: widget.maxWidth ?? 260,
        maxHeight: widget.maxHeight ?? 360,
      ),
      child: content,
    );
  }

  String _formatDuration(double seconds) {
    final totalSecs = seconds.round();
    final mins = totalSecs ~/ 60;
    final secs = totalSecs % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }
}

/// A widget for showing a media expired state in a bubble.
class MediaExpiredBubble extends StatelessWidget {
  const MediaExpiredBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_off_outlined, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 8),
          const Text(
            'Media expired',
            style: TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
