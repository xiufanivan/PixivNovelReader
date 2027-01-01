import 'package:flutter_test/flutter_test.dart';
import 'package:pixez/features/novel/reader/novel_reader_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reader settings persist volume keys and page animation', () async {
    SharedPreferences.setMockInitialValues({});
    final defaults = await NovelReaderPrefs.load();
    expect(defaults.volumeKeyTurn, isFalse);
    expect(defaults.pageAnimation, NovelPageAnimation.slide);

    await NovelReaderPrefs.save(
      defaults.copyWith(
        volumeKeyTurn: true,
        pageAnimation: NovelPageAnimation.fade,
      ),
    );
    final loaded = await NovelReaderPrefs.load();
    expect(loaded.volumeKeyTurn, isTrue);
    expect(loaded.pageAnimation, NovelPageAnimation.fade);
  });

  test('reader settings persist brightness and follow-system mode', () async {
    SharedPreferences.setMockInitialValues({});
    final defaults = await NovelReaderPrefs.load();
    expect(defaults.followSystemBrightness, isTrue);
    expect(defaults.brightness, 1);
    await NovelReaderPrefs.save(
      defaults.copyWith(brightness: 0.55, followSystemBrightness: false),
    );
    final loaded = await NovelReaderPrefs.load();
    expect(loaded.followSystemBrightness, isFalse);
    expect(loaded.brightness, closeTo(0.55, 0.001));
  });

  test('unknown page animation falls back to slide', () async {
    SharedPreferences.setMockInitialValues({
      'novel_reader_page_animation': 'unknown',
    });
    final loaded = await NovelReaderPrefs.load();
    expect(loaded.pageAnimation, NovelPageAnimation.slide);
  });
}
