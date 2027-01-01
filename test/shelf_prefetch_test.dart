import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/novel/widgets/novel_lighting_list.dart';
import 'package:pixez/features/novel/widgets/novel_lighting_store.dart';

void main() {
  testWidgets('prefetched lighting list renders without a spinner', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    var calls = 0;
    Future<Response> source() async {
      calls++;
      return Response(
        requestOptions: RequestOptions(path: '/v1/novel/follow'),
        statusCode: 200,
        data: {
          'novels': [
            {
              'id': 1,
              'title': 'Prefetched Novel',
              'caption': '',
              'restrict': 0,
              'x_restrict': 0,
              'is_original': true,
              'image_urls': {'square_medium': '', 'medium': '', 'large': ''},
              'create_date': '2026-01-01T00:00:00',
              'tags': <Map<String, dynamic>>[],
              'page_count': 1,
              'text_length': 100,
              'user': {
                'id': 2,
                'name': 'Author',
                'account': 'a',
                'profile_image_urls': {'medium': ''},
                'is_followed': false,
              },
              'series': {'id': null, 'title': null},
              'is_bookmarked': false,
              'total_bookmarks': 1,
              'total_view': 1,
              'visible': true,
              'total_comments': 0,
              'is_muted': false,
              'is_mypixiv_only': false,
              'is_x_restricted': false,
              'novel_ai_type': 0,
            }
          ],
          'next_url': null,
        },
      );
    }

    final tag = 'shelf_follow_test';
    final sub = container.listen(novelLightingStoreProvider(tag), (_, __) {});
    addTearDown(sub.close);
    await container.read(novelLightingStoreProvider(tag).notifier).bind(source);
    expect(calls, 1);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: NovelLightingList(
              futureGet: source,
              providerTag: tag,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Prefetched Novel'), findsOneWidget);
    expect(calls, 1);
  });
}
