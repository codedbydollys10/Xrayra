import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class XrayValidationResult {
  final bool isValid;
  final String message;

  const XrayValidationResult({
    required this.isValid,
    required this.message,
  });
}

class XrayValidator {
  XrayValidator._();

  static final XrayValidator instance = XrayValidator._();

  Future<XrayValidationResult> validateImage(
    Uint8List bytes,
    String filename,
  ) async {
    try {
      final path = filename.toLowerCase();

      final allowedExtensions = ['.jpg', '.jpeg', '.png'];
      final hasAllowedExtension =
      allowedExtensions.any((ext) => path.endsWith(ext));

      if (!hasAllowedExtension) {
        return const XrayValidationResult(
          isValid: false,
          message: 'X-ray images only. Please upload JPG, JPEG, or PNG.',
        );
      }

      if (bytes.isEmpty) {
        return const XrayValidationResult(
          isValid: false,
          message: 'The selected image is empty. Choose another image.',
        );
      }

      if (bytes.length > 20 * 1024 * 1024) {
        return const XrayValidationResult(
          isValid: false,
          message: 'Image exceeds the 20 MB upload limit.',
        );
      }

      final decoded = img.decodeImage(bytes);

      if (decoded == null) {
        return const XrayValidationResult(
          isValid: false,
          message: 'Invalid image format. Please upload a chest X-ray image.',
        );
      }

      if (decoded.width < 256 || decoded.height < 256) {
        return const XrayValidationResult(
          isValid: false,
          message: 'Image is too small. Please upload a clear chest X-ray.',
        );
      }

      final analysis = _analyzeImage(decoded);

      if (!analysis.isLikelyXray) {
        return const XrayValidationResult(
          isValid: false,
          message:
          'X-ray image only. Please upload a chest X-ray image, not a normal photo.',
        );
      }

      return const XrayValidationResult(
        isValid: true,
        message: 'Valid X-ray image.',
      );
    } catch (error) {
      return XrayValidationResult(
        isValid: false,
        message: 'Image validation failed while reading or decoding it: $error',
      );
    }
  }

  _XrayImageStats _analyzeImage(img.Image image) {
    final stepX = math.max(1, image.width ~/ 80);
    final stepY = math.max(1, image.height ~/ 80);

    double totalColorDifference = 0.0;
    double minLuma = 255.0;
    double maxLuma = 0.0;
    int count = 0;
    final redValues = <double>[];
    final greenValues = <double>[];
    final blueValues = <double>[];

    for (int y = 0; y < image.height; y += stepY) {
      for (int x = 0; x < image.width; x += stepX) {
        final pixel = image.getPixel(x, y);

        final r = pixel.r.toDouble();
        final g = pixel.g.toDouble();
        final b = pixel.b.toDouble();

        final colorDifference =
            ((r - g).abs() + (g - b).abs() + (r - b).abs()) / 3.0;

        final luma = (0.299 * r) + (0.587 * g) + (0.114 * b);

        totalColorDifference += colorDifference;
        minLuma = math.min(minLuma, luma).toDouble();
        maxLuma = math.max(maxLuma, luma).toDouble();
        redValues.add(r);
        greenValues.add(g);
        blueValues.add(b);
        count++;
      }
    }

    final double avgColorDifference =
    count == 0 ? 255.0 : totalColorDifference / count;
    final double contrastRange = maxLuma - minLuma;

    final channelCorrelations = [
      _correlation(redValues, greenValues),
      _correlation(greenValues, blueValues),
      _correlation(redValues, blueValues),
    ];
    final bool grayscaleLike = avgColorDifference <= 22.0 ||
        channelCorrelations.every((correlation) => correlation >= 0.985);
    final bool hasXrayContrast = contrastRange >= 45.0;

    return _XrayImageStats(
      avgColorDifference: avgColorDifference,
      contrastRange: contrastRange,
      isLikelyXray: grayscaleLike && hasXrayContrast,
    );
  }

  double _correlation(List<double> first, List<double> second) {
    if (first.length != second.length || first.isEmpty) return 0.0;

    final firstMean = first.reduce((a, b) => a + b) / first.length;
    final secondMean = second.reduce((a, b) => a + b) / second.length;

    var covariance = 0.0;
    var firstVariance = 0.0;
    var secondVariance = 0.0;

    for (var index = 0; index < first.length; index++) {
      final firstDelta = first[index] - firstMean;
      final secondDelta = second[index] - secondMean;
      covariance += firstDelta * secondDelta;
      firstVariance += firstDelta * firstDelta;
      secondVariance += secondDelta * secondDelta;
    }

    if (firstVariance == 0.0 || secondVariance == 0.0) return 0.0;
    return covariance / math.sqrt(firstVariance * secondVariance);
  }
}

class _XrayImageStats {
  final double avgColorDifference;
  final double contrastRange;
  final bool isLikelyXray;

  const _XrayImageStats({
    required this.avgColorDifference,
    required this.contrastRange,
    required this.isLikelyXray,
  });
}