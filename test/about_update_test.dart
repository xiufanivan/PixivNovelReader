import 'package:flutter_test/flutter_test.dart';
import 'package:pixez/features/about/about_links.dart';

void main() {
  test('compares release tags by numeric version parts', () {
    expect(AppUpdateService.isNewerVersion('v0.3.8', '0.3.7'), isTrue);
    expect(AppUpdateService.isNewerVersion('v0.3.10', '0.3.9'), isTrue);
    expect(AppUpdateService.isNewerVersion('v0.3.7', '0.3.7'), isFalse);
    expect(AppUpdateService.isNewerVersion('v0.3.6', '0.3.7'), isFalse);
  });
}
