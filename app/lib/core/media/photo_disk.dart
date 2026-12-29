import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

typedef KeptPhoto = ({Uint8List bytes, String version});

/// The photos already read in the app's own cache folder until sign-out
class PhotoDisk {
  PhotoDisk({this._cache = getApplicationCacheDirectory});

  final Future<Directory> Function() _cache;

  static const int _versionLength = 32;

  Future<Directory> _folder() async =>
      Directory('${(await _cache()).path}/photos');

  Future<File> _file(String name) async =>
      File('${(await _folder()).path}/${Uri.encodeComponent(name)}');

  Future<KeptPhoto?> read(String name) => _try(() async {
    final File file = await _file(name);
    if (!file.existsSync()) return null;
    final Uint8List all = await file.readAsBytes();
    if (all.length <= _versionLength) return null;
    return (
      version: ascii.decode(all.sublist(0, _versionLength)),
      bytes: all.sublist(_versionLength),
    );
  });

  Future<void> write(String name, KeptPhoto photo) => _try(() async {
    final File file = await _file(name);
    await file.parent.create(recursive: true);
    // Moved into place whole so a photo cut half way is never read
    final File part = File('${file.path}.part');
    await part.writeAsBytes(<int>[
      ...ascii.encode(photo.version),
      ...photo.bytes,
    ], flush: true);
    await part.rename(file.path);
  });

  Future<void> remove(String name) => _try(() async {
    final File file = await _file(name);
    if (file.existsSync()) await file.delete();
  });

  Future<void> clear() => _try(() async {
    final Directory folder = await _folder();
    if (folder.existsSync()) await folder.delete(recursive: true);
  });

  // The app works the same without this folder
  Future<T?> _try<T>(Future<T?> Function() action) async {
    try {
      return await action();
    } on Exception catch (error) {
      debugPrint('The kept photos were not reached: ${error.runtimeType}');
      return null;
    }
  }
}
