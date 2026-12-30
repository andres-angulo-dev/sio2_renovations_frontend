import 'package:image_picker/image_picker.dart';

/// Outside the web, image_picker already reduces the photos when they are picked.
Future<XFile> reducePhoto(XFile file, {required int maxSide, required double quality}) async => file;
