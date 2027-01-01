import 'package:flutter_test/flutter_test.dart';
import 'package:pixez/core/utils/image_decode_size.dart';

void main() {
  test('decode extent converts logical size using device pixel ratio', () {
    expect(ImageDecodeSize.extent(58, 3), 174);
    expect(ImageDecodeSize.extent(116, 2.5), 290);
    expect(ImageDecodeSize.extent(100, 1.5), 150);
  });

  test('decode extent ignores invalid sizes and caps huge values', () {
    expect(ImageDecodeSize.extent(null, 3), isNull);
    expect(ImageDecodeSize.extent(double.infinity, 3), isNull);
    expect(ImageDecodeSize.extent(0, 3), isNull);
    expect(ImageDecodeSize.extent(-10, 3), isNull);
    expect(ImageDecodeSize.extent(5000, 3), ImageDecodeSize.defaultMaxExtent);
    expect(
      ImageDecodeSize.extent(5000, 3, maxExtent: 1024),
      1024,
    );
  });

  test('resolve prefers finite width, falls back to finite height', () {
    final widthDriven = ImageDecodeSize.resolve(
      width: 58,
      height: 80,
      devicePixelRatio: 3,
    );
    expect(widthDriven.width, 174);
    expect(widthDriven.height, isNull);

    final heightDriven = ImageDecodeSize.resolve(
      width: double.infinity,
      height: 200,
      devicePixelRatio: 3,
    );
    expect(heightDriven.width, isNull);
    expect(heightDriven.height, 600);

    final unconstrained = ImageDecodeSize.resolve(
      width: double.infinity,
      height: double.infinity,
      devicePixelRatio: 3,
    );
    expect(unconstrained.width, isNull);
    expect(unconstrained.height, isNull);
  });
}
