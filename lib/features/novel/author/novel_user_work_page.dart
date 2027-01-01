import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/core/types.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/widgets/novel_lighting_list.dart';

class NovelUserWorkPage extends ConsumerStatefulWidget {
  final int id;
  final String tag;

  const NovelUserWorkPage({Key? key, required this.id, required this.tag})
    : super(key: key);

  @override
  _NovelUserWorkPageState createState() => _NovelUserWorkPageState();
}

class _NovelUserWorkPageState extends ConsumerState<NovelUserWorkPage>
    with AutomaticKeepAliveClientMixin {
  late final FutureGet _futureGet = () => apiClient.getUserNovels(widget.id);

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return NovelLightingList(
      futureGet: _futureGet,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    );
  }
}
