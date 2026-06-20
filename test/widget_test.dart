import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:riverpond_feed/main.dart';
import 'package:riverpond_feed/widgets/skeleton_card.dart';

void main() {
  testWidgets('Feed screen renders skeleton cards or feed content on startup',
      (WidgetTester tester) async {
    // Wrap the app in a ProviderScope so Riverpod providers are available.
    await tester.pumpWidget(
      const ProviderScope(child: RiverpondApp()),
    );

    // On the very first frame the FeedController triggers an async load,
    // so the UI shows skeleton loading cards.
    expect(find.byType(SkeletonCard), findsWidgets);

    // Let async microtasks (the fallback mock-data path) complete.
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // After settling the app should either show feed cards or the empty state —
    // in either case the skeleton should be gone.
    expect(find.byType(SkeletonCard), findsNothing);
  });
}
