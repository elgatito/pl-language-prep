import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// A device as the platform reports it; only the id is used to select it.
class AudioDevice {
  const AudioDevice(this.id, this.label);
  final String id;
  final String label;

  Map<String, String> toJson() => {'id': id, 'label': label};

  static AudioDevice? fromJson(Object? j) => j is Map && j['id'] is String
      ? AudioDevice(j['id'] as String, '${j['label'] ?? j['id']}')
      : null;

  @override
  bool operator ==(Object other) => other is AudioDevice && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

/// Per-machine choices; null means "System default".
class AppSettings {
  const AppSettings({this.input, this.output});
  final AudioDevice? input, output;

  Map<String, Object?> toJson() => {
    'input': input?.toJson(),
    'output': output?.toJson(),
  };

  AppSettings.fromJson(Map j)
    : input = AudioDevice.fromJson(j['input']),
      output = AudioDevice.fromJson(j['output']);
}

/// `<root>/settings.json`, outside every profile so an export never carries it.
class AppSettingsFile {
  AppSettingsFile(Directory root)
    : _file = File(p.join(root.path, 'settings.json'));
  final File _file;

  AppSettings load() {
    try {
      final j = jsonDecode(_file.readAsStringSync());
      if (j is Map) return AppSettings.fromJson(j);
    } catch (_) {} // missing or corrupted: defaults
    return const AppSettings();
  }

  void save(AppSettings s) {
    _file.parent.createSync(recursive: true);
    _file.writeAsStringSync(jsonEncode(s.toJson()));
  }
}
