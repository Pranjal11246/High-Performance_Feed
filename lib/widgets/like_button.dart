import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/post.dart';
import '../providers/feed_provider.dart';

class LikeButton extends ConsumerStatefulWidget {
  final Post post;
  final void Function(String) onError;

  const LikeButton({
    super.key,
    required this.post,
    required this.onError,
  });

  @override
  ConsumerState<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends ConsumerState<LikeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
      lowerBound: 0.85,
      upperBound: 1.0,
      value: 1.0,
    );
    _scale = _ctrl;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onTap() {
    // quick bounce animation
    _ctrl.reverse().then((_) => _ctrl.forward());

    ref.read(feedProvider.notifier).tapLike(
      widget.post.id,
      onRevert: () => widget.post.isLiked,
      showError: widget.onError,
    );
  }

  @override
  Widget build(BuildContext context) {
    final liked = widget.post.isLiked;
    final count = widget.post.likeCount;

    return GestureDetector(
      onTap: _onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            ScaleTransition(
              scale: _scale,
              child: Icon(
                liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: liked ? const Color(0xFFFF4E6A) : const Color(0xFF6B6B80),
                size: 22,
              ),
            ),
            const SizedBox(width: 6),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, -0.3),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: Text(
                '$count',
                key: ValueKey(count),
                style: TextStyle(
                  color: liked ? const Color(0xFFFF4E6A) : const Color(0xFF6B6B80),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
