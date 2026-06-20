import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../models/post.dart';

class FeedRepository {
  final SupabaseClient _db;

  FeedRepository(this._db);

  // Returns [kPageSize] posts after [cursor] (exclusive).
  // cursor is the created_at of the last loaded item (ISO string).
  // On first load pass null to get the newest items.
  Future<List<Post>> fetchPosts({String? cursor}) async {
    var builder = _db
        .from('posts')
        .select('id, created_at, media_thumb_url, media_mobile_url, media_raw_url, like_count, is_liked');

    if (cursor != null) {
      builder = builder.lt('created_at', cursor);
    }

    final rows = await builder
        .order('created_at', ascending: false)
        .limit(kPageSize);

    return rows.map((r) => Post.fromJson(r)).toList();
  }

  // Optimistic like uses a dedicated Supabase RPC to atomically
  // toggle the like and update the count, so we don't have race
  // conditions with direct UPDATE calls.
  Future<void> toggleLike({
    required String postId,
    required bool wantLiked,
  }) async {
    await _db.rpc('toggle_post_like', params: {
      'p_post_id': postId,
      'p_user_id': currentUserId,
      'p_liked': wantLiked,
    });
  }
}
