import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// All user-selected photos must pass through this boundary before Storage.
const int photoMaxUploadBytes = 200 * 1024;
const int photoMaxInputBytes = 25 * 1024 * 1024;
const int photoMaxInputPixels = 64 * 1000 * 1000;
const int photoMaxEdge = 1200;

class PhotoPreparationException implements Exception {
  const PhotoPreparationException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Cannot be constructed from arbitrary bytes outside this file.
final class PreparedPhoto {
  PreparedPhoto._(Uint8List data, this.originalBytes, this.width, this.height)
      : _data = data.asUnmodifiableView();

  final Uint8List _data;
  final int originalBytes, width, height;

  Uint8List get bytes => _data;
  int get finalBytes => _data.lengthInBytes;
  String get contentType => 'image/jpeg';

  bool get validForUpload =>
      finalBytes >= 4 &&
      finalBytes <= photoMaxUploadBytes &&
      width > 0 &&
      height > 0 &&
      math.max(width, height) <= photoMaxEdge &&
      _data[0] == 0xff &&
      _data[1] == 0xd8 &&
      _data[2] == 0xff &&
      _data[finalBytes - 2] == 0xff &&
      _data[finalBytes - 1] == 0xd9;

  String get sizeSummary =>
      'قبل: ${(originalBytes / 1024).toStringAsFixed(1)} KB · بعد: ${(finalBytes / 1024).toStringAsFixed(1)} KB';
}

Future<PreparedPhoto> preparePickedPhoto(XFile file) async {
  if (await file.length() > photoMaxInputBytes) {
    throw const PhotoPreparationException('الصورة كبيرة جداً؛ اختار صورة أقل من 25 ميغابايت.');
  }
  return preparePhotoBytes(await file.readAsBytes());
}

/// Decode at the requested size (not full resolution), keep the first frame,
/// and use only pixels for the new JPEG so EXIF/GPS and other metadata never go
/// to Storage. No fallback to the original bytes on any error.
Future<PreparedPhoto> preparePhotoBytes(Uint8List original) async {
  if (original.isEmpty || original.lengthInBytes > photoMaxInputBytes) {
    throw const PhotoPreparationException('اختار صورة صالحة أقل من 25 ميغابايت.');
  }

  // Native Flutter decoding can also handle platform-supported photo formats.
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? decoded;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(original);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final width = descriptor.width;
    final height = descriptor.height;
    if (width <= 0 || height <= 0 || width * height > photoMaxInputPixels) {
      throw const PhotoPreparationException('دقة الصورة عالية جداً؛ اختار صورة أصغر.');
    }

    final scale = math.min(1.0, photoMaxEdge / math.max(width, height));
    codec = await descriptor.instantiateCodec(
      targetWidth: math.max(1, (width * scale).round()),
      targetHeight: math.max(1, (height * scale).round()),
    );
    decoded = (await codec.getNextFrame()).image;
    // Some web/platform decoders can return a different target size.
    if (decoded.width <= 0 ||
        decoded.height <= 0 ||
        math.max(decoded.width, decoded.height) > photoMaxEdge) {
      throw const PhotoPreparationException('تعذر تصغير الصورة؛ اختار صورة أصغر.');
    }
    final data = await decoded.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    if (data == null) {
      throw const PhotoPreparationException('تعذر قراءة الصورة.');
    }

    final encoded = await compute(
      _encodePhoto,
      _Pixels(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        decoded.width,
        decoded.height,
      ),
    );
    final photo = PreparedPhoto._(
      encoded.bytes,
      original.lengthInBytes,
      encoded.width,
      encoded.height,
    );
    if (!photo.validForUpload) {
      throw const PhotoPreparationException('تعذر ضغط الصورة إلى 200 KB؛ اختار صورة أصغر.');
    }
    return photo;
  } on PhotoPreparationException {
    rethrow;
  } catch (_) {
    throw const PhotoPreparationException('تعذر فتح أو ضغط الصورة؛ جرّب JPG أو PNG أو WebP أخرى.');
  } finally {
    decoded?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}

class _Pixels {
  const _Pixels(this.rgba, this.width, this.height);
  final Uint8List rgba;
  final int width, height;
}

class _Jpeg {
  const _Jpeg(this.bytes, this.width, this.height);
  final Uint8List bytes;
  final int width, height;
}

// No source metadata is copied: the JPEG encoder receives a new 8-bit RGB
// raster. Transparent PNG pixels are composited onto white (JPEG has no alpha).
_Jpeg _encodePhoto(_Pixels pixels) {
  final width = pixels.width;
  final height = pixels.height;
  final bytes = pixels.rgba;
  if (width <= 0 ||
      height <= 0 ||
      math.max(width, height) > photoMaxEdge ||
      bytes.lengthInBytes != width * height * 4) {
    throw const PhotoPreparationException('تعذر قراءة ألوان الصورة.');
  }

  final raster = img.Image(width: width, height: height, numChannels: 3);
  int offset = 0;
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++, offset += 4) {
      final alpha = bytes[offset + 3];
      int overWhite(int value) => (value * alpha + 255 * (255 - alpha) + 127) ~/ 255;
      raster.setPixelRgb(x, y, overWhite(bytes[offset]), overWhite(bytes[offset + 1]), overWhite(bytes[offset + 2]));
    }
  }

  final initialEdge = math.max(width, height);
  final minEdge = math.min(initialEdge, 480);
  int edge = initialEdge;
  while (true) {
    final ratio = edge / initialEdge;
    final image = edge == initialEdge
        ? raster
        : img.copyResize(
            raster,
            width: math.max(1, (width * ratio).round()),
            height: math.max(1, (height * ratio).round()),
            interpolation: img.Interpolation.average,
          );
    // Prefer spatial detail and good quality. Shrink dimensions only if every
    // acceptable quality at this size exceeds the byte budget.
    for (final quality in const [88, 80, 72, 64]) {
      final jpeg = img.encodeJpg(image, quality: quality, chroma: img.JpegChroma.yuv420);
      if (jpeg.lengthInBytes <= photoMaxUploadBytes) {
        return _Jpeg(jpeg, image.width, image.height);
      }
    }
    if (edge <= minEdge) break;
    edge = math.max(minEdge, (edge * .8).floor());
  }
  throw const PhotoPreparationException('تعذر ضغط الصورة إلى 200 KB بجودة مناسبة؛ اختار صورة أصغر.');
}
