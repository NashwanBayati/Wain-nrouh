import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:wain_nrouh/firebase_service.dart';
import 'package:wain_nrouh/photo_preparation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void checkJpeg(PreparedPhoto photo) {
    expect(photo.validForUpload, isTrue);
    expect(photo.contentType, 'image/jpeg');
    expect(photo.finalBytes, lessThanOrEqualTo(200 * 1024));
    expect(math.max(photo.width, photo.height), lessThanOrEqualTo(1200));
    expect(ExperiencePhotoService.imageContentType(photo.bytes), 'image/jpeg');
    final decoded = img.decodeJpg(photo.bytes);
    expect(decoded, isNotNull);
    expect(decoded!.width, photo.width);
    expect(decoded.height, photo.height);
  }

  test('real bundled landmark photo uses picker path and meets byte budget', () async {
    final asset = await rootBundle.load('assets/landmarks/h3.jpg');
    final original = asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes);
    final file = XFile.fromData(original, name: 'landmark.jpg', mimeType: 'image/jpeg');
    expect(original.lengthInBytes, greaterThan(200 * 1024));
    final photo = await preparePickedPhoto(file);
    checkJpeg(photo);
    expect(photo.originalBytes, original.lengthInBytes);
    expect(photo.finalBytes, lessThan(photo.originalBytes));
    expect(photo.sizeSummary, contains('KB'));
    // Observable sizes for CI logs, not a claimed live Firebase upload.
    // ignore: avoid_print
    print('landmark: ${photo.originalBytes} -> ${photo.finalBytes} bytes, ${photo.width}x${photo.height}');
  });

  test('a detailed portrait shrinks long edge, preserves aspect and compresses', () async {
    final source = img.Image(width: 720, height: 1500, numChannels: 3);
    final random = math.Random(123);
    for (int y = 0; y < source.height; y++) {
      for (int x = 0; x < source.width; x++) {
        source.setPixelRgb(x, y, random.nextInt(256), random.nextInt(256), random.nextInt(256));
      }
    }
    final original = img.encodeJpg(source, quality: 100);
    final photo = await preparePhotoBytes(original);
    checkJpeg(photo);
    expect(photo.originalBytes, original.lengthInBytes);
    expect(photo.finalBytes, lessThan(photo.originalBytes));
    expect(photo.height, greaterThan(photo.width));
    expect(photo.width / photo.height, closeTo(720 / 1500, .01));
    // ignore: avoid_print
    print('detailed portrait: ${photo.originalBytes} -> ${photo.finalBytes} bytes, ${photo.width}x${photo.height}');
  });

  test('small transparent PNG is not enlarged; JPEG has white background', () async {
    final source = img.Image(width: 80, height: 40, numChannels: 4);
    for (int y = 0; y < source.height; y++) {
      for (int x = 0; x < source.width; x++) {
        source.setPixelRgba(x, y, 0, 0, 0, 0);
      }
    }
    final photo = await preparePhotoBytes(img.encodePng(source));
    checkJpeg(photo);
    expect(photo.width, 80);
    expect(photo.height, 40);
    final pixel = img.decodeJpg(photo.bytes)!.getPixel(0, 0);
    expect(pixel.r, greaterThan(240));
    expect(pixel.g, greaterThan(240));
    expect(pixel.b, greaterThan(240));
  });

  test('JPEG EXIF orientation is applied and source metadata is absent', () async {
    final source = img.Image(width: 640, height: 400, numChannels: 3);
    final jpeg = img.encodeJpg(source);
    // APP1 EXIF, little-endian TIFF, one orientation entry (6 = 90 degrees CW).
    const exif = [
      0xff, 0xe1, 0x00, 0x22,
      0x45, 0x78, 0x69, 0x66, 0x00, 0x00,
      0x49, 0x49, 0x2a, 0x00, 0x08, 0x00, 0x00, 0x00,
      0x01, 0x00, 0x12, 0x01, 0x03, 0x00, 0x01, 0x00,
      0x00, 0x00, 0x06, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    ];
    const privateComment = 'Private GPS test metadata';
    final comment = privateComment.codeUnits;
    final tagged = Uint8List.fromList([
      ...jpeg.take(2),
      ...exif,
      0xff, 0xfe, 0, comment.length + 2, ...comment,
      ...jpeg.skip(2),
    ]);
    final photo = await preparePhotoBytes(tagged);
    checkJpeg(photo);
    expect(photo.width, 400);
    expect(photo.height, 640);
    final output = String.fromCharCodes(photo.bytes);
    expect(output.contains('Exif\u0000\u0000'), isFalse);
    expect(output.contains(privateComment), isFalse);
  });

  test('malformed, empty and oversized inputs fail with no fallback payload', () async {
    await expectLater(preparePhotoBytes(Uint8List(0)), throwsA(isA<PhotoPreparationException>()));
    await expectLater(preparePhotoBytes(Uint8List.fromList([1, 2, 3, 4])), throwsA(isA<PhotoPreparationException>()));
    await expectLater(preparePhotoBytes(Uint8List(photoMaxInputBytes + 1)), throwsA(isA<PhotoPreparationException>()));
  });

  test('both upload boundaries require the prepared object, not picker bytes', () {
    // Compile-time regression guard for the Storage-service entrypoints.
    final Future<String?> Function(PreparedPhoto, String) restaurantOrHistory =
        FirebaseServiceExtras.uploadRestaurantPhoto;
    final Future<bool> Function(String, PreparedPhoto) visitor =
        ExperiencePhotoService.submit;
    expect(restaurantOrHistory, isA<Function>());
    expect(visitor, isA<Function>());
  });
}
