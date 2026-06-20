import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:riverpond_feed/repositories/feed_repository.dart';

void main() {
  test('test fetchPosts from Supabase', () async {
    const supabaseUrl = 'https://kqvkhbgjaxfojypqtoou.supabase.co';
    const supabaseAnonKey = 'sb_publishable_iH8VjnupnbaNvsE4ODad3Q_kcdZOb_w';

    final client = SupabaseClient(supabaseUrl, supabaseAnonKey);
    final repo = FeedRepository(client);

    try {
      final posts = await repo.fetchPosts();
      print('SUCCESS: fetched ${posts.length} posts');
      for (final post in posts) {
        print('Post: ${post.id}, ${post.createdAt}');
      }
    } catch (e) {
      print('FAILURE ERROR: $e');
    }
  });
}
