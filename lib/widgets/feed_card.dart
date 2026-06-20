import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/post.dart';
import 'like_button.dart';
import '../screens/detail/post_detail_screen.dart';

class FeedCard extends StatelessWidget {
  final Post post;
  final void Function(String) onError;

  const FeedCard({
    super.key,
    required this.post,
    required this.onError,
  });

  @override
  Widget build(BuildContext context) {
    // We calculate cache width once per card build.
    // Using actual screen width means the image is decoded to exactly
    // the resolution it'll be displayed at — no wasted memory.
    final screenWidth = MediaQuery.of(context).size.width.toInt();

    return RepaintBoundary(
      // RepaintBoundary isolates this card into its own layer.
      // The GPU won't redraw sibling cards when this card's like
      // count animates — huge win for a fast-scrolling list.
      child: GestureDetector(
        onTap: () => _openDetail(context),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C24),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 32,
                spreadRadius: 3,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Thumbnail ─────────────────────────────────────
              Hero(
                tag: post.id,
                child: ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                  child: CachedNetworkImage(
                    imageUrl: post.mediaThumbUrl,
                    width: double.infinity,
                    height: 260,
                    fit: BoxFit.cover,
                    memCacheWidth: screenWidth,
                    // No full-res in the feed — only thumb.
                    // memCacheWidth ensures we don't decode a larger
                    // bitmap than what the viewport actually needs.
                    placeholder: (context, url) => Container(
                      height: 260,
                      color: const Color(0xFF252530),
                    ),
                    errorWidget: (context, url, err) => Container(
                      height: 260,
                      color: const Color(0xFF252530),
                      child: const Icon(Icons.broken_image_outlined,
                          color: Color(0xFF4A4A5A)),
                    ),
                  ),
                ),
              ),

              // ── Metadata ─────────────────────────────────────
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    // fake avatar — in a real app this would come from the user relation
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xFF2E2E42),
                      child: Text(
                        post.id.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFF7C6AF7),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Anonymous',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            _timeAgo(post.createdAt),
                            style: const TextStyle(
                              color: Color(0xFF6B6B80),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    LikeButton(post: post, onError: onError),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        reverseTransitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, secondary) => PostDetailScreen(post: post),
        transitionsBuilder: (context, anim, secondary, child) {
          return FadeTransition(opacity: anim, child: child);
        },
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
