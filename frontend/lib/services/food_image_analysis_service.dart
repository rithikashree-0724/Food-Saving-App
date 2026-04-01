import 'dart:io';
import 'dart:math' as math;
import 'package:image/image.dart' as img;

class FoodImageAnalysisService {
  static Future<Map<String, dynamic>> analyze(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    final decoded = img.decodeImage(bytes);

    if (decoded == null) {
      return const {
        'quality_score': 40,
        'flags': ['contaminated'],
      };
    }

    final resized = img.copyResize(decoded, width: 160);
    final totalPixels = resized.width * resized.height;
    var darkPixels = 0;
    var greenPixels = 0;
    var unusualPixels = 0;
    var redHeavyPixels = 0;
    double brightnessTotal = 0;

    for (final pixel in resized) {
      final r = pixel.r.toDouble();
      final g = pixel.g.toDouble();
      final b = pixel.b.toDouble();
      final brightness = (0.299 * r) + (0.587 * g) + (0.114 * b);
      brightnessTotal += brightness;

      if (brightness < 55) darkPixels++;
      if (g > r * 1.18 && g > b * 1.15 && g > 65) greenPixels++;
      if ((r - g).abs() > 90 || (g - b).abs() > 90 || (r - b).abs() > 90) {
        unusualPixels++;
      }
      if (r > 140 && r > g * 1.25 && r > b * 1.25) redHeavyPixels++;
    }

    final avgBrightness = brightnessTotal / totalPixels;
    final darkRatio = darkPixels / totalPixels;
    final greenRatio = greenPixels / totalPixels;
    final unusualRatio = unusualPixels / totalPixels;
    final redHeavyRatio = redHeavyPixels / totalPixels;

    final flags = <String>[];
    var qualityScore = 100;

    if (greenRatio > 0.08) {
      flags.add('mold_detected');
      qualityScore -= 50;
    }
    if (unusualRatio > 0.28 || avgBrightness < 65 || avgBrightness > 205) {
      flags.add('discoloration');
      qualityScore -= 20;
    }
    if (darkRatio > 0.36 || (darkRatio > 0.22 && redHeavyRatio > 0.16)) {
      flags.add('burnt');
      qualityScore -= 10;
    }
    if (unusualRatio > 0.38 || (greenRatio > 0.03 && darkRatio > 0.22)) {
      flags.add('contaminated');
      qualityScore -= 20;
    }

    return {
      'quality_score': math.max(0, math.min(100, qualityScore)),
      'flags': flags,
    };
  }
}
