import 'dart:convert';
import 'dart:math';

class PackPhoto {
  const PackPhoto({
    required this.id,
    required this.file,
    required this.topics,
    required this.tags,
    required this.sceneSpec,
  });

  factory PackPhoto.fromJson(Map<String, dynamic> j) => PackPhoto(
    id: j['id'] as String,
    file: j['file'] as String,
    topics: List<int>.from(j['topics'] as List),
    tags: List<String>.from(j['tags'] as List),
    sceneSpec: j['sceneSpec'] as String,
  );

  final String id;
  final String file;

  /// b1.json topic block numbers (1-17).
  final List<int> topics;
  final List<String> tags;
  final String sceneSpec;
}

List<PackPhoto> parsePhotoPack(String json) => [
  for (final p in (jsonDecode(json) as Map)['photos'] as List)
    PackPhoto.fromJson(p as Map<String, dynamic>),
];

/// Prefers a photo of [topic] not in [avoidIds], then any not avoided, then any.
PackPhoto pickPackPhoto(
  List<PackPhoto> photos,
  int topic,
  Set<String> avoidIds,
  Random random,
) {
  bool fresh(PackPhoto p) => !avoidIds.contains(p.id);
  final pool = [
    photos.where((p) => fresh(p) && p.topics.contains(topic)).toList(),
    photos.where(fresh).toList(),
    photos,
  ].firstWhere((l) => l.isNotEmpty);
  return pool[random.nextInt(pool.length)];
}
