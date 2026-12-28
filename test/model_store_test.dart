import 'dart:io';

import 'package:card304/model_store.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final content = List<int>.generate(5000, (i) => i % 251);
  final file = (
    name: 'm.bin',
    bytes: content.length,
    sha256: sha256.convert(content).toString(),
  );
  late HttpServer server;
  late Directory dir;
  late List<int> served;
  final ranges = <String?>[];

  setUp(() async {
    served = content;
    ranges.clear();
    dir = await Directory.systemTemp.createTemp('models');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final range = request.headers.value(HttpHeaders.rangeHeader);
      ranges.add(range);
      var from = 0;
      if (range != null) {
        from = int.parse(range.substring('bytes='.length, range.length - 1));
        request.response.statusCode = HttpStatus.partialContent;
      }
      request.response.add(served.sublist(from));
      await request.response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
    await dir.delete(recursive: true);
  });

  ModelStore store() => ModelStore(
    dir,
    files: [file],
    baseUrl: 'http://127.0.0.1:${server.port}',
  );

  test('downloads, checks and reports progress', () async {
    final models = store();
    expect(models.ready, isFalse);
    var last = 0;
    await models.download((n) => last = n);
    expect(models.ready, isTrue);
    expect(last, content.length);
    expect(File('${dir.path}/m.bin').readAsBytesSync(), content);
  });

  test('continues a half downloaded file', () async {
    File('${dir.path}/m.bin.part').writeAsBytesSync(content.sublist(0, 2000));
    await store().download((_) {});
    expect(ranges, ['bytes=2000-']);
    expect(File('${dir.path}/m.bin').readAsBytesSync(), content);
  });

  test('keeps a short download for the next try', () async {
    served = content.sublist(0, 3000);
    await expectLater(store().download((_) {}), throwsA(isA<HttpException>()));
    expect(File('${dir.path}/m.bin.part').lengthSync(), 3000);
    served = content;
    await store().download((_) {});
    expect(store().ready, isTrue);
  });

  test('throws away a damaged file', () async {
    served = List<int>.filled(content.length, 1);
    await expectLater(store().download((_) {}), throwsA(isA<HttpException>()));
    expect(dir.listSync(), isEmpty);
  });
}
