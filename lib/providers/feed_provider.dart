import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../models/post.dart';
import '../repositories/feed_repository.dart';

// ──────────────────────────────────────────────────────────────
// Repository provider
// ──────────────────────────────────────────────────────────────

final feedRepositoryProvider = Provider<FeedRepository>((ref) {
  return FeedRepository(Supabase.instance.client);
});

// ──────────────────────────────────────────────────────────────
// Mock data (used when Supabase is unreachable)
// ──────────────────────────────────────────────────────────────

/// A curated set of 16 high-quality Unsplash photos used as local
/// fallback when the remote Supabase project is paused or offline.
final _mockPosts = List<Post>.unmodifiable([
  _mockPost('a1', 'photo-1506905925346-21bda4d32df4', 4821, 12),
  _mockPost('a2', 'photo-1469474968028-56623f02e42e', 3104, 6),
  _mockPost('a3', 'photo-1501854140801-50d01698950b', 7203, 31),
  _mockPost('a4', 'photo-1447752875215-b2761acb3c5d', 2985, 8),
  _mockPost('a5', 'photo-1433086966358-54859d0ed716', 5678, 22),
  _mockPost('a6', 'photo-1455218873509-8097305ee378', 1349, 4),
  _mockPost('a7', 'photo-1507003211169-0a1dd7228f2d', 9001, 47),
  _mockPost('a8', 'photo-1524504388940-b1c1722653e1', 6120, 19),
  _mockPost('a9', 'photo-1519125323398-675f0ddb6308', 3310, 9),
  _mockPost('a10', 'photo-1531366936337-7c912a4589a7', 4456, 15),
  _mockPost('a11', 'photo-1509233725247-49e657c54213', 8821, 38),
  _mockPost('a12', 'photo-1516912481808-3406841bd33c', 2217, 7),
  _mockPost('a13', 'photo-1484950763426-56b5bf172dbb', 5904, 25),
  _mockPost('a14', 'photo-1489599849927-2ee91cede3ba', 3750, 11),
  _mockPost('a15', 'photo-1501426026826-31c667bdf23d', 6633, 28),
  _mockPost('a16', 'photo-1497436072909-60f360e1d4b1', 4102, 14),
]);

Post _mockPost(String id, String photoSlug, int likes, int daysAgo) {
  final thumb = 'https://images.unsplash.com/$photoSlug?w=400&q=80&auto=format';
  final mobile = 'https://images.unsplash.com/$photoSlug?w=1080&q=85&auto=format';
  final raw = 'https://images.unsplash.com/$photoSlug?w=2560&q=90&auto=format';
  return Post(
    id: id,
    createdAt: DateTime.now().subtract(Duration(days: daysAgo)),
    mediaThumbUrl: thumb,
    mediaMobileUrl: mobile,
    mediaRawUrl: raw,
    likeCount: likes,
    isLiked: false,
  );
}

// ──────────────────────────────────────────────────────────────
// State type
// ──────────────────────────────────────────────────────────────

class FeedState {
  final List<Post> posts;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;
  /// True when the backend is unreachable and we are serving local mock posts.
  final bool isFallback;

  const FeedState({
    this.posts = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
    this.isFallback = false,
  });

  FeedState copyWith({
    List<Post>? posts,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? error,
    bool clearError = false,
    bool? isFallback,
  }) {
    return FeedState(
      posts: posts ?? this.posts,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : error ?? this.error,
      isFallback: isFallback ?? this.isFallback,
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Feed controller (Notifier)
// ──────────────────────────────────────────────────────────────

class FeedController extends Notifier<FeedState> {
  // Per-post debounce timers. Key = post id.
  final _likeTimers = <String, Timer>{};
  // Track the intended final state while debouncing.
  final _pendingLike = <String, bool>{};

  @override
  FeedState build() {
    // Load first page when provider is first read.
    Future.microtask(loadFirst);
    return const FeedState(isLoading: true);
  }

  FeedRepository get _repo => ref.read(feedRepositoryProvider);

  Future<void> loadFirst() async {
    state = state.copyWith(isLoading: true, clearError: true, isFallback: false);
    try {
      final posts = await _repo.fetchPosts();
      state = state.copyWith(
        posts: posts,
        isLoading: false,
        hasMore: posts.length >= kPageSize,
      );
    } catch (e) {
      // Backend is unreachable (paused Supabase, no network, etc.).
      // Serve the first page of local mock posts so the app remains usable.
      final firstPage = _mockPosts.take(kPageSize).toList();
      state = state.copyWith(
        posts: firstPage,
        isLoading: false,
        hasMore: _mockPosts.length > kPageSize,
        isFallback: true,
        clearError: true,
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;

    state = state.copyWith(isLoadingMore: true);

    if (state.isFallback) {
      // Paginate through mock data locally.
      await Future.delayed(const Duration(milliseconds: 400));
      final loaded = state.posts.length;
      final next = _mockPosts.skip(loaded).take(kPageSize).toList();
      state = state.copyWith(
        posts: [...state.posts, ...next],
        isLoadingMore: false,
        hasMore: loaded + next.length < _mockPosts.length,
      );
      return;
    }

    try {
      final cursor = state.posts.last.createdAt.toIso8601String();
      final next = await _repo.fetchPosts(cursor: cursor);
      state = state.copyWith(
        posts: [...state.posts, ...next],
        isLoadingMore: false,
        hasMore: next.length >= kPageSize,
      );
    } catch (e) {
      // Don't blow up the whole feed if pagination fails.
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> refresh() => loadFirst();

  // ── Optimistic like with debounced RPC ──────────────────────

  void tapLike(String postId, {required bool Function() onRevert, required void Function(String) showError}) {
    final idx = state.posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;

    final current = state.posts[idx];
    final wantLiked = !current.isLiked;
    final delta = wantLiked ? 1 : -1;

    // Optimistic update immediately
    final updated = current.copyWith(
      isLiked: wantLiked,
      likeCount: current.likeCount + delta,
    );
    final newList = [...state.posts];
    newList[idx] = updated;
    state = state.copyWith(posts: newList);

    // Track pending intent
    _pendingLike[postId] = wantLiked;

    // Cancel any existing timer for this post
    _likeTimers[postId]?.cancel();

    // Debounce the actual RPC by 300ms
    _likeTimers[postId] = Timer(
      const Duration(milliseconds: kLikeDebounceMs),
      () => _flushLike(postId, showError: showError),
    );
  }

  Future<void> _flushLike(String postId, {required void Function(String) showError}) async {
    final wantLiked = _pendingLike[postId];
    if (wantLiked == null) return;
    _pendingLike.remove(postId);

    // In fallback mode, keep the optimistic like as confirmed in-memory.
    if (state.isFallback) return;

    try {
      await _repo.toggleLike(postId: postId, wantLiked: wantLiked);
    } catch (_) {
      // Revert on failure
      final idx = state.posts.indexWhere((p) => p.id == postId);
      if (idx != -1) {
        final current = state.posts[idx];
        final reverted = current.copyWith(
          isLiked: !wantLiked,
          likeCount: current.likeCount + (wantLiked ? -1 : 1),
        );
        final newList = [...state.posts];
        newList[idx] = reverted;
        state = state.copyWith(posts: newList);
      }
      showError("Couldn't update your like. Check connection and try again.");
    }
  }
}

// ──────────────────────────────────────────────────────────────
// Public provider
// ──────────────────────────────────────────────────────────────

final feedProvider = NotifierProvider<FeedController, FeedState>(
  FeedController.new,
);
