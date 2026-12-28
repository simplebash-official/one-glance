// The card models are not inside the app: they are downloaded once from a GitHub release, checked,
// and kept on the phone.
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

typedef ModelFile = ({String name, int bytes, String sha256});

/// The files of release [_release]. A new export needs a new release tag, sizes and hashes.
const List<ModelFile> modelFiles = [
  (
    name: 'model_960.tflite',
    bytes: 38144857,
    sha256: '91cddc9f7a6fa5e42fc3c5bcfe3320d079325832a477cd6be5d45966d875eb68',
  ),
  (
    name: 'model_1280.tflite',
    bytes: 38321258,
    sha256: 'c5b94b9125219f781d584b4a6b3c9524703442045e1ee2c862e47779b2dda240',
  ),
];

const String _release =
    'https://github.com/simplebash-official/one-glance/releases/download/models-v1';

/// How long the server may stay silent before the download is given up.
const Duration _silence = Duration(seconds: 30);

class ModelStore {
  ModelStore(this.dir, {this.files = modelFiles, this.baseUrl = _release});

  /// Kept out of backups by android/app/src/main/res/xml/data_extraction_rules.xml.
  static Future<ModelStore> open() async {
    final support = await getApplicationSupportDirectory();
    return ModelStore(Directory('${support.path}/models'));
  }

  final Directory dir;
  final List<ModelFile> files;
  final String baseUrl;

  int get totalBytes => files.fold(0, (sum, f) => sum + f.bytes);

  File _file(ModelFile f) => File('${dir.path}/${f.name}');

  /// A file only gets its real name after its hash was checked, so the size is enough here.
  bool _has(ModelFile f) {
    final file = _file(f);
    return file.existsSync() && file.lengthSync() == f.bytes;
  }

  bool get ready => files.every(_has);

  /// Downloads what is missing, continuing a half downloaded file. [onProgress] gets the bytes on
  /// the phone so far, out of [totalBytes].
  Future<void> download(void Function(int received) onProgress) async {
    await dir.create(recursive: true);
    final client = HttpClient()..connectionTimeout = _silence;
    try {
      var before = 0;
      for (final f in files) {
        if (!_has(f)) {
          await _fetch(client, f, (n) => onProgress(before + n));
        }
        before += f.bytes;
        onProgress(before);
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _fetch(
    HttpClient client,
    ModelFile f,
    void Function(int received) onProgress,
  ) async {
    final part = File('${_file(f).path}.part');
    var have = part.existsSync() ? part.lengthSync() : 0;
    if (have > f.bytes) {
      part.deleteSync();
      have = 0;
    }
    if (have < f.bytes) {
      final request = await client.getUrl(Uri.parse('$baseUrl/${f.name}'));
      if (have > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$have-');
      }
      final response = await request.close().timeout(_silence);
      // A server that ignores the range sends the whole file again.
      if (response.statusCode == HttpStatus.ok) {
        have = 0;
      } else if (response.statusCode != HttpStatus.partialContent) {
        throw HttpException('HTTP ${response.statusCode} for ${f.name}');
      }
      final sink = part.openWrite(
        mode: have == 0 ? FileMode.write : FileMode.append,
      );
      try {
        await for (final chunk in response.timeout(_silence)) {
          sink.add(chunk);
          have += chunk.length;
          onProgress(have);
        }
      } finally {
        await sink.close();
      }
    }
    // Too short: keep it, the next try continues from here.
    if (have < f.bytes) throw HttpException('${f.name} stopped at $have bytes');
    final path = part.path;
    final hash = await Isolate.run(
      () async => (await sha256.bind(File(path).openRead()).first).toString(),
    );
    if (hash != f.sha256) {
      part.deleteSync();
      throw HttpException('${f.name} arrived damaged');
    }
    part.renameSync(_file(f).path);
  }
}
