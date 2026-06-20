import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../providers/feed_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/feed_card.dart';
import '../../widgets/skeleton_card.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _scrollController = ScrollController();
  bool _fallbackBannerShown = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final pos = _scrollController.position;
    final threshold = pos.maxScrollExtent * kScrollLoadThreshold;
    if (pos.pixels >= threshold) {
      ref.read(feedProvider.notifier).loadMore();
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF2A2A36),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(feedProvider);

    // Show the offline/fallback banner exactly once per session.
    ref.listen<FeedState>(feedProvider, (previous, next) {
      if (next.isFallback && !_fallbackBannerShown) {
        _fallbackBannerShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: const [
                  Icon(Icons.cloud_off_rounded, color: Color(0xFFFFBE4F), size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Backend offline — showing local preview feed',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF2A2A3E),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 5),
            ),
          );
        });
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riverpond'),
        actions: [
          if (state.isFallback)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Tooltip(
                message: 'Offline — showing local preview',
                child: Icon(Icons.cloud_off_rounded, color: const Color(0xFFFFBE4F), size: 20),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFF2E2E42),
              child: const Text(
                'U',
                style: TextStyle(
                  color: Color(0xFF7C6AF7),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(feedProvider.notifier).refresh(),
        color: const Color(0xFF7C6AF7),
        backgroundColor: const Color(0xFF1C1C24),
        child: _buildBody(state),
      ),
    );
  }

  Widget _buildBody(FeedState state) {
    // Initial load — show 5 skeleton cards
    if (state.isLoading && state.posts.isEmpty) {
      return ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 5,
        itemBuilder: (context, idx) => const SkeletonCard(),
      );
    }

    if (state.error != null && state.posts.isEmpty) {
      return _ErrorState(
        message: state.error!,
        onRetry: () => ref.read(feedProvider.notifier).loadFirst(),
      );
    }

    if (state.posts.isEmpty) {
      return const EmptyFeedState();
    }

    return ListView.builder(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      // +1 for the bottom loader
      itemCount: state.posts.length + 1,
      itemBuilder: (context, index) {
        if (index == state.posts.length) {
          // Bottom of list
          if (state.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFF7C6AF7),
                  ),
                ),
              ),
            );
          }
          if (!state.hasMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  '✦  you\'re all caught up  ✦',
                  style: TextStyle(
                    color: Color(0xFF3A3A4A),
                    fontSize: 13,
                    letterSpacing: 1,
                  ),
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        }

        final post = state.posts[index];
        return FeedCard(
          key: ValueKey(post.id),
          post: post,
          onError: _showError,
        );
      },
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 52, color: Color(0xFF3A3A4A)),
            const SizedBox(height: 20),
            const Text(
              'Couldn\'t load the feed',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF6B6B80), fontSize: 13),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C6AF7),
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
