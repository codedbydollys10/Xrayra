import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:xrayra/services/xray_validator.dart';

Uint8List makeGrayscaleTestImage() {
  final image = img.Image(width: 320, height: 320);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final shade = x < image.width ~/ 2 ? 24 : 220;
      image.setPixelRgb(x, y, shade, shade, shade);
    }
  }
  return Uint8List.fromList(img.encodeJpg(image));
}

Uint8List makeTintedXrayTestImage() {
  final image = img.Image(width: 320, height: 320);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final shade = x < image.width ~/ 2 ? 48 : 220;
      image.setPixelRgb(x, y, shade - 36, shade, shade - 34);
    }
  }
  return Uint8List.fromList(img.encodeJpg(image));
}

Uint8List makeColorPhotoTestImage() {
  final image = img.Image(width: 320, height: 320);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      image.setPixelRgb(
        x,
        y,
        x * 255 ~/ (image.width - 1),
        y * 255 ~/ (image.height - 1),
        (x + y) % 256,
      );
    }
  }
  return Uint8List.fromList(img.encodeJpg(image));
}

void main() {
  final validator = XrayValidator.instance;

  test('accepts a decodable grayscale JPEG with adequate dimensions', () async {
    final result = await validator.validateImage(
      makeGrayscaleTestImage(),
      'sample.JPG',
    );

    expect(result.isValid, isTrue);
  });

  test(
    'accepts a consistently tinted radiograph but rejects a color photo',
    () async {
      final tintedRadiograph = await validator.validateImage(
        makeTintedXrayTestImage(),
        'tinted-xray.jpg',
      );
      final colorPhoto = await validator.validateImage(
        makeColorPhotoTestImage(),
        'photo.jpg',
      );

      expect(tintedRadiograph.isValid, isTrue);
      expect(colorPhoto.isValid, isFalse);
    },
  );

  test('rejects unsupported extensions and undersized images', () async {
    final bytes = makeGrayscaleTestImage();

    final unsupported = await validator.validateImage(bytes, 'sample.gif');
    final smallImage = img.Image(width: 128, height: 128);
    final undersized = await validator.validateImage(
      Uint8List.fromList(img.encodePng(smallImage)),
      'sample.png',
    );

    expect(unsupported.isValid, isFalse);
    expect(unsupported.message, contains('JPG, JPEG, or PNG'));
    expect(undersized.isValid, isFalse);
    expect(undersized.message, contains('too small'));
  });

  test(
    'reports unreadable image data instead of a generic verification error',
    () async {
      final result = await validator.validateImage(
        Uint8List.fromList([1, 2, 3]),
        'sample.jpg',
      );

      expect(result.isValid, isFalse);
      expect(result.message, contains('Invalid image format'));
    },
  );
}
