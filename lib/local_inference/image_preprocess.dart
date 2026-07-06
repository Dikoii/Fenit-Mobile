/// Turns a captured photo into the letterboxed, normalized input tensor the
/// exported YOLO-pose TFLite model expects, and provides the inverse
/// transform needed to map model-space coordinates back to the original
/// photo's pixel space (mirrors Ultralytics' default `LetterBox` + the
/// automatic unletterbox it applies to `results.boxes`/`results.keypoints`).
library;

import 'dart:typed_data';

import 'package:image/image.dart' as img;

class LetterboxResult {
  final Float32List inputTensor; // NHWC, 1 x size x size x 3, normalized 0-1
  final int modelSize;
  final double scale;
  final double padX;
  final double padY;
  final int origWidth;
  final int origHeight;

  const LetterboxResult({
    required this.inputTensor,
    required this.modelSize,
    required this.scale,
    required this.padX,
    required this.padY,
    required this.origWidth,
    required this.origHeight,
  });

  /// Maps a point in the padded model-input space back to original-image
  /// pixel space.
  (double, double) unletterboxPoint(double x, double y) {
    return ((x - padX) / scale, (y - padY) / scale);
  }
}

LetterboxResult preprocessForModel(Uint8List fileBytes, {int modelSize = 640}) {
  var image = img.decodeImage(fileBytes);
  if (image == null) {
    throw ArgumentError('Could not decode image bytes.');
  }
  image = img.bakeOrientation(image);

  final origWidth = image.width;
  final origHeight = image.height;

  final scaleW = modelSize / origWidth;
  final scaleH = modelSize / origHeight;
  final actualScale = scaleW < scaleH ? scaleW : scaleH;

  final newW = (origWidth * actualScale).round();
  final newH = (origHeight * actualScale).round();

  final resized = img.copyResize(
    image,
    width: newW,
    height: newH,
    interpolation: img.Interpolation.linear,
  );

  final padX = ((modelSize - newW) / 2).floorToDouble();
  final padY = ((modelSize - newH) / 2).floorToDouble();

  final canvas = img.Image(width: modelSize, height: modelSize);
  img.fill(canvas, color: img.ColorRgb8(114, 114, 114));
  img.compositeImage(canvas, resized, dstX: padX.round(), dstY: padY.round());

  final tensor = Float32List(modelSize * modelSize * 3);
  int i = 0;
  for (int y = 0; y < modelSize; y++) {
    for (int x = 0; x < modelSize; x++) {
      final pixel = canvas.getPixel(x, y);
      tensor[i++] = pixel.r / 255.0;
      tensor[i++] = pixel.g / 255.0;
      tensor[i++] = pixel.b / 255.0;
    }
  }

  return LetterboxResult(
    inputTensor: tensor,
    modelSize: modelSize,
    scale: actualScale,
    padX: padX,
    padY: padY,
    origWidth: origWidth,
    origHeight: origHeight,
  );
}
