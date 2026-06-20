# Riverpond Feed

A high-performance social feed built with Flutter, Riverpod and Supabase. This was a technical assignment focused on scroll performance, memory management, and resilient UX patterns.

---

## Architecture

I kept it pretty flat. There are no separate "use case" classes, no DI containers, no repository interfaces with implementations. Each layer does one job:

- **models/** — plain Dart classes, `fromJson` + `copyWith`. Nothing else.
- **repositories/** — raw Supabase calls. No caching logic here, that lives in the provider.
- **providers/** — all the state. `FeedController` is a `Notifier` and holds pagination state, optimistic updates and debounce timers.
- **screens/** — UI only. They read from providers and call controller methods.
- **widgets/** — reusable leaf widgets. None of them own state except the like button (which owns the bounce animation).

I deliberately avoided breaking things into service layers because this is a feed, not an accounting system. Services would just be extra files to maintain for no benefit.

---

## Performance Decisions

### RepaintBoundary on every card

Each `FeedCard` is wrapped in a `RepaintBoundary`. This promotes the card to its own GPU compositing layer. When the like count animates inside one card, Flutter only repaints that single layer rather than the entire visible list. At 60fps this makes a noticeable difference when the user taps rapidly.

The shadow (`blurRadius: 32, spreadRadius: 3`) is expensive to repaint. Without RepaintBoundary, any animation anywhere on the screen would trigger repaints of all visible shadows. With it, each card's shadow is cached on the GPU.

### memCacheWidth for image memory

In `FeedCard` I pass `memCacheWidth: screenWidth` to `CachedNetworkImage`. This tells the image decoder to downscale the bitmap during decode to match the display width rather than keeping the full native resolution in RAM.

Without this, a 4K image would be decoded into a ~48MB RGBA buffer even though it's displayed in a 400px-wide card slot. With it, we decode to roughly 400×533px which is ~850KB. That's a ~56× memory reduction per image. With 10+ images loaded simultaneously, this is essential.

### Feed only loads thumbnails

`mediaMobileUrl` and `mediaRawUrl` are never touched in the feed. Only `mediaThumbUrl` is loaded. Mobile and raw URLs are fetched lazily in the detail screen. This means the feed page's memory budget stays bounded regardless of how many posts have been scrolled past (because CachedNetworkImage evicts old images from its LRU cache).

---

## Infinite Scroll

The strategy is cursor-based pagination using `created_at` as the cursor. When `loadMore()` runs it sends the `created_at` of the last loaded post and fetches items older than that. This avoids offset-based pagination drift (if a new post is inserted while the user is scrolling, offset pagination skips one item or duplicates one — cursor-based doesn't).

The scroll listener fires when the position crosses 80% of `maxScrollExtent`. `loadMore()` is guarded with an `isLoadingMore` flag so parallel requests can't stack.

```dart
if (pos.pixels >= pos.maxScrollExtent * 0.80) {
  ref.read(feedProvider.notifier).loadMore();
}
```

---

## Optimistic Updates

When a user taps like:

1. The UI updates instantly — `isLiked` and `likeCount` change immediately in the provider state.
2. A 300ms debounce timer starts for that specific post ID.
3. If the user taps again within 300ms, the timer resets. Only the final intended state gets sent to Supabase.
4. If the RPC fails (no network), the state reverts and a SnackBar appears.

The debounce is per-post, not global. Spamming a like button on post A doesn't block taps on post B.

### Spam click test

The assignment mentions 15 taps in 2 seconds. Here's what happens:

- Taps 1–15: each tap immediately toggles the icon and count. The user sees instant feedback on every single tap.
- Network: only one RPC fires 300ms after the last tap. The database never sees 15 writes.
- If the user ends on "liked" → one `toggle_post_like(liked: true)` call.
- If the user ends on "unliked" → one `toggle_post_like(liked: false)` call.

---

## Offline Recovery

If the Supabase RPC fails after an optimistic update:

1. The catch block inside `_flushLike` reverts the in-memory state using `copyWith`.
2. A SnackBar shows: *"Couldn't update your like. Check connection and try again."*
3. The UI snaps back cleanly. No stuck state.

I don't retry automatically because retry logic without exponential backoff can cause request storms. The user seeing a snackbar and tapping the heart again is good enough for a social like feature.

---

## Hero Animation

The Hero tag is `post.id`. Both `FeedCard` and `PostDetailScreen` use the same tag on their image widget, so Flutter's Hero system handles the transition automatically.

In the detail screen, the thumb is shown first (from cache, instant). Then `mediaMobileUrl` loads in the background. When it's ready, `AnimatedSwitcher` fades it in over the thumb. The user never sees a blank image.

---

## Challenges

**Debounce per-post**: I initially used a single global debounce timer. That broke when a user liked two different posts quickly — the second tap cancelled the first post's pending RPC. Switching to a Map keyed by post ID fixed it.

**Hero + CachedNetworkImage**: The Hero animation sometimes showed a flicker because CachedNetworkImage re-requested the image during the animation. Setting `memCacheWidth` consistently on both the feed card and detail screen ensured the cache key matched and the image was served from memory.

**RepaintBoundary placement**: I first put it inside the card's Column, which was too low in the tree and didn't actually isolate the shadow repaints. Moving it to wrap the entire card container fixed the profiler readings.

---

## Setup

1. Create a `posts` table in Supabase with the columns matching the `Post` model.
2. Create a `toggle_post_like(p_post_id, p_user_id, p_liked)` RPC function.
3. Replace `_supabaseUrl` and `_supabaseAnonKey` in `main.dart`.
4. Run `flutter pub get` then `flutter run`.

The app uses a hardcoded `currentUserId = 'user_123'`. In production you'd replace this with the authenticated user's ID from `Supabase.instance.client.auth.currentUser`.
