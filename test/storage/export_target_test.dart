import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/storage/export_target.dart';

void main() {
  late Directory dir;
  late File src;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('export_target');
    src = File('${dir.path}/src.bin')..writeAsBytesSync([1, 2, 3]);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('target name is sanitised', () {
    expect(exportTarget(dir, 'A/b:c').path, '${dir.path}/A_b_c.pltp');
    expect(exportTarget(dir, '  ').path, '${dir.path}/profile.pltp');
  });

  test('copies a new file without asking', () async {
    final out = await saveExport(src, dir, 'Anna', (_) => fail('asked'));
    expect(out!.readAsBytesSync(), [1, 2, 3]);
  });

  test('existing file is overwritten only when confirmed', () async {
    File('${dir.path}/Anna.pltp').writeAsStringSync('old');
    expect(await saveExport(src, dir, 'Anna', (_) async => false), isNull);
    expect(File('${dir.path}/Anna.pltp').readAsStringSync(), 'old');
    await saveExport(src, dir, 'Anna', (_) async => true);
    expect(File('${dir.path}/Anna.pltp').readAsBytesSync(), [1, 2, 3]);
  });

  test('export never takes the zip as bytes', () {
    // exportProfile writes to a File; the screen must not read the result into memory.
    final api = File('lib/storage/transfer.dart').readAsStringSync();
    expect(
      api,
      contains(
        'Future<void> exportProfile(ProfileStore store, String id, File out)',
      ),
    );
    final screen = File('lib/app/profiles_screen.dart').readAsStringSync();
    expect(screen, isNot(contains('readAsBytes')));
    expect(screen, isNot(contains('bytes:')));
  });
}
