import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

import '../themes/app_colors.dart';

/// A horizontal strip of square thumbnails. Tapping one opens the full-screen
/// viewer at that image, where the rest can be swiped through.
class ImageThumbRow extends StatelessWidget {
  const ImageThumbRow({
    super.key,
    required this.urls,
    this.size = 100,
    this.heroPrefix = 'img',
  });

  final List<String> urls;
  final double size;
  final String heroPrefix;

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => _Thumb(
          url: urls[i],
          size: size,
          heroTag: '$heroPrefix-$i',
          onTap: () => FullScreenImageViewer.open(
            context,
            urls: urls,
            initialIndex: i,
            heroPrefix: heroPrefix,
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.url,
    required this.size,
    required this.heroTag,
    required this.onTap,
  });

  final String url;
  final double size;
  final String heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Hero(
        tag: heroTag,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: CachedNetworkImage(
            imageUrl: url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(
              width: size,
              height: size,
              color: AppColors.lightBorder.withValues(alpha: 0.4),
              child: const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            errorWidget: (_, __, ___) => Container(
              width: size,
              height: size,
              color: AppColors.lightBorder.withValues(alpha: 0.4),
              child: const Icon(Icons.broken_image_outlined, size: 20),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen, pinch-to-zoom viewer. Swipe left/right for the other images.
class FullScreenImageViewer extends StatefulWidget {
  const FullScreenImageViewer({
    super.key,
    required this.urls,
    this.initialIndex = 0,
    this.heroPrefix = 'img',
  });

  final List<String> urls;
  final int initialIndex;
  final String heroPrefix;

  static Future<void> open(
    BuildContext context, {
    required List<String> urls,
    int initialIndex = 0,
    String heroPrefix = 'img',
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => FullScreenImageViewer(
          urls: urls,
          initialIndex: initialIndex,
          heroPrefix: heroPrefix,
        ),
      ),
    );
  }

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer> {
  late final PageController _controller = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: widget.urls.length > 1
            ? Text(
                '${_index + 1} of ${widget.urls.length}',
                style: const TextStyle(fontSize: 15),
              )
            : null,
      ),
      body: PhotoViewGallery.builder(
        pageController: _controller,
        itemCount: widget.urls.length,
        onPageChanged: (i) => setState(() => _index = i),
        backgroundDecoration: const BoxDecoration(color: Colors.black),
        loadingBuilder: (_, __) =>
            const Center(child: CircularProgressIndicator()),
        builder: (_, i) => PhotoViewGalleryPageOptions(
          imageProvider: CachedNetworkImageProvider(widget.urls[i]),
          heroAttributes: PhotoViewHeroAttributes(
            tag: '${widget.heroPrefix}-$i',
          ),
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 3,
        ),
      ),
    );
  }
}

/// Dialog that lays every image out in a scrollable row. Tapping one opens it
/// full screen, so the viewer can then step through them one by one.
class ImageGalleryDialog extends StatelessWidget {
  const ImageGalleryDialog({
    super.key,
    required this.urls,
    this.title,
    this.subtitle,
    this.heroPrefix = 'gallery',
  });

  final List<String> urls;
  final String? title;
  final String? subtitle;
  final String heroPrefix;

  static Future<void> open(
    BuildContext context, {
    required List<String> urls,
    String? title,
    String? subtitle,
    String heroPrefix = 'gallery',
  }) {
    if (urls.isEmpty) return Future.value();
    return showDialog(
      context: context,
      builder: (_) => ImageGalleryDialog(
        urls: urls,
        title: title,
        subtitle: subtitle,
        heroPrefix: heroPrefix,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title ?? 'Photos',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty)
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${urls.length} ${urls.length == 1 ? 'photo' : 'photos'} · tap to view',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            ImageThumbRow(urls: urls, size: 120, heroPrefix: heroPrefix),
          ],
        ),
      ),
    );
  }
}
