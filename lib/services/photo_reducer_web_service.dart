import 'dart:async';
import 'dart:js_interop';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:web/web.dart' as web;

const String _jpeg = 'image/jpeg';

/// Returns a lighter JPEG copy of a photo, at most [maxSide] pixels on its longest side,
/// with a [quality] between 0 and 1. The copy also loses the hidden data of the photo
/// (GPS position, camera model).
/// The original is returned when the browser cannot read it, or when the copy would not
/// be lighter: a photo is never lost because it could not be reduced.
///
/// image_picker has options for this, but on the web its pickMultipleMedia ignores them
/// (checked with image_picker_for_web 3.1.1).
Future<XFile> reducePhoto(XFile file, {required int maxSide, required double quality}) async {
  try {
    final image = web.HTMLImageElement()..src = file.path;
    await image.decode().toDart;

    final scale = min(1.0, maxSide / max(image.naturalWidth, image.naturalHeight));
    final width = (image.naturalWidth * scale).round();
    final height = (image.naturalHeight * scale).round();
    final canvas = web.HTMLCanvasElement()
      ..width = width
      ..height = height;
    canvas.context2D
      ..fillStyle = '#ffffff'.toJS // JPEG has no transparency: a transparent plan would turn black
      ..fillRect(0, 0, width, height)
      ..drawImage(image, 0, 0, width, height);

    final copy = await _toJpeg(canvas, quality);
    if (copy == null || copy.size >= await file.length()) return file;

    web.URL.revokeObjectURL(file.path); // Frees the original, several MB, from the memory of the browser

    return XFile(
      web.URL.createObjectURL(copy),
      name: '${file.name.replaceFirst(RegExp(r'\.[^.]*$'), '')}.jpg',
      mimeType: _jpeg,
      length: copy.size,
    );
  } catch (error) {
    debugPrint('Photo sent without reduction: $error');
    return file;
  }
}

/// Encodes the drawing as JPEG; null when the browser fails to do it.
Future<web.Blob?> _toJpeg(web.HTMLCanvasElement canvas, double quality) {
  final completer = Completer<web.Blob?>();
  canvas.toBlob(((web.Blob? blob) => completer.complete(blob)).toJS, _jpeg, quality.toJS);
  return completer.future;
}
