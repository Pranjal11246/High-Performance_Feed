import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../models/post.dart';

class PostDetailScreen extends StatefulWidget {
  final Post post;

  const PostDetailScreen({super.key, required this.post});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  // null = not started, 0..1 = progress, -1 = done, -2 = error
  double? _downloadProgress;

  Post get post => widget.post;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Hero(
              tag: post.id,
              // The Hero child shows the thumbnail from cache immediately.
              // Then we load mediaMobileUrl in the background and fade it in.
              child: _ImageTransition(
                thumbUrl: post.mediaThumbUrl,
                mobileUrl: post.mediaMobileUrl,
                onMobileLoaded: () {},
              ),
            ),
          ),
          _BottomBar(
            post: post,
            downloadProgress: _downloadProgress,
            onDownload: _startDownload,
          ),
        ],
      ),
    );
  }

  Future<void> _startDownload() async {
    if (_downloadProgress != null) return;
    setState(() => _downloadProgress = 0.0);

    try {
      final request = http.Request('GET', Uri.parse(post.mediaRawUrl));
      final response = await request.send();
      final total = response.contentLength ?? 0;
      int received = 0;
      final bytes = <int>[];

      await for (final chunk in response.stream) {
        bytes.addAll(chunk);
        received += chunk.length;
        if (total > 0) {
          setState(() => _downloadProgress = received / total);
        }
      }

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/riverpond_${post.id}.jpg');
      await file.writeAsBytes(bytes);

      setState(() => _downloadProgress = -1);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved to ${file.path}'),
            backgroundColor: const Color(0xFF2A2A36),
          ),
        );
      }
    } catch (e) {
      setState(() => _downloadProgress = -2);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Download failed. Try again.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }
}

// ── Image transition: thumb → mobile ────────────────────────────────────────

class _ImageTransition extends StatefulWidget {
  final String thumbUrl;
  final String mobileUrl;
  final VoidCallback onMobileLoaded;

  const _ImageTransition({
    required this.thumbUrl,
    required this.mobileUrl,
    required this.onMobileLoaded,
  });

  @override
  State<_ImageTransition> createState() => _ImageTransitionState();
}

class _ImageTransitionState extends State<_ImageTransition> {
  bool _showMobile = false;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Thumb always visible behind
        CachedNetworkImage(
          imageUrl: widget.thumbUrl,
          fit: BoxFit.cover,
          memCacheWidth: MediaQuery.of(context).size.width.toInt(),
        ),
        // Mobile res loads async and fades in over the thumb
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: _showMobile
              ? CachedNetworkImage(
                  key: const ValueKey('mobile'),
                  imageUrl: widget.mobileUrl,
                  fit: BoxFit.cover,
                )
              : CachedNetworkImage(
                  key: const ValueKey('loading'),
                  imageUrl: widget.mobileUrl,
                  fit: BoxFit.cover,
                  imageBuilder: (context, img) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() => _showMobile = true);
                        widget.onMobileLoaded();
                      }
                    });
                    return const SizedBox.shrink();
                  },
                  placeholder: (context, url) => const SizedBox.shrink(),
                  errorWidget: (context, url, err) => const SizedBox.shrink(),
                ),
        ),
      ],
    );
  }
}

// ── Bottom bar with metadata + download button ───────────────────────────────

class _BottomBar extends StatelessWidget {
  final Post post;
  final double? downloadProgress;
  final VoidCallback onDownload;

  const _BottomBar({
    required this.post,
    required this.downloadProgress,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = downloadProgress == -1;
    final isError = downloadProgress == -2;
    final inProgress = downloadProgress != null && !isDone && !isError;

    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0D0F),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.favorite_rounded,
                  color: Color(0xFFFF4E6A), size: 18),
              const SizedBox(width: 6),
              Text(
                '${post.likeCount} likes',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              Text(
                _formatDate(post.createdAt),
                style: const TextStyle(
                  color: Color(0xFF6B6B80),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (inProgress) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: downloadProgress,
                backgroundColor: const Color(0xFF2A2A36),
                color: const Color(0xFF7C6AF7),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${((downloadProgress ?? 0) * 100).toStringAsFixed(0)}%  downloading...',
              style: const TextStyle(color: Color(0xFF6B6B80), fontSize: 12),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isDone ? null : onDownload,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDone
                      ? const Color(0xFF2A3A2A)
                      : const Color(0xFF7C6AF7),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                icon: Icon(isDone
                    ? Icons.check_rounded
                    : isError
                        ? Icons.refresh_rounded
                        : Icons.download_rounded),
                label: Text(isDone
                    ? 'Saved!'
                    : isError
                        ? 'Retry Download'
                        : 'Download High Resolution'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
