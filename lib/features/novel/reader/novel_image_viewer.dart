import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/core/widgets/pixiv_image.dart';
import 'package:pixez/app/app_container.dart';
import 'package:pixez/core/services/hoster.dart';
import 'package:pixez/core/services/pixiv_image_source.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/data/stores/save_store.dart';
import 'package:pixez/data/stores/user_setting.dart';

class NovelImageViewerPage extends StatelessWidget {
  final String imageUrl;

  const NovelImageViewerPage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('查看插图', style: TextStyle(fontSize: 16)),
        actions: [
          IconButton(
            tooltip: '保存图片',
            icon: const Icon(Icons.save_alt_rounded),
            onPressed: () => saveNovelImage(context, imageUrl),
          ),
        ],
      ),
      body: SafeArea(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: SizedBox.expand(
            child: Center(
              child: PixivImage(
                imageUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.contain,
                fade: false,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> saveNovelImage(BuildContext context, String url) async {
  try {
    final userSetting = appContainer.read(userSettingProvider);
    final sourceUrl = PixivImageSource.resolve(
      url,
      networkMode: userSetting.networkMode,
      pictureSource: userSetting.pictureSource,
    );
    final fileInfo = await pixivCacheManager?.getFileFromCache(sourceUrl);
    final bytes = fileInfo == null ? null : await fileInfo.file.readAsBytes();
    final Uint8List data;
    if (bytes != null) {
      data = bytes;
    } else {
      final dio = Dio();
      final response = await dio.get<List<int>>(
        sourceUrl,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {...Hoster.header(url: url)},
        ),
      );
      final list = response.data;
      if (list == null || list.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(I18n.of(context).failed)));
        }
        return;
      }
      data = Uint8List.fromList(list);
    }

    final uri = Uri.tryParse(url);
    String fileName = (uri != null && uri.pathSegments.isNotEmpty)
        ? uri.pathSegments.last
        : '';
    if (fileName.isEmpty) {
      fileName = 'uploaded_${DateTime.now().millisecondsSinceEpoch}.jpg';
    } else if (!fileName.contains('.')) {
      fileName = '$fileName.jpg';
    }
    await appContainer
        .read(saveStoreProvider)
        .saveToGalleryWithUser(data, 'novel', 0, 0, fileName);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(I18n.of(context).saved)));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(I18n.of(context).failed)));
    }
  }
}
