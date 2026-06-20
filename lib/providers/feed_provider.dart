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
// State type
// ──────────────────────────────────────────────────────────────

class FeedState {
  final List<Post> posts;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;

  const FeedState({
    this.posts = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
  });

  FeedState copyWith({
    List<Post>? posts,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? error,
    bool clearError = false,
  }) {
    return FeedState(
      posts: posts ?? this.posts,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : error ?? this.error,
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
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final posts = await _repo.fetchPosts();
      state = state.copyWith(
        posts: posts,
        isLoading: false,
        hasMore: posts.length >= kPageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;

    state = state.copyWith(isLoadingMore: true);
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
