/// Buckets metadata [category] keys into list-section keys (see `doc/prayer_categories.md`).
/// `shabbat` / `holidays` / `hanukkah` → one bucket; `non_prayer_songs` / `camp_youth` → one bucket.
String? prayerCategoryBucketKey(String? category) {
  if (category == null || category.isEmpty) return null;
  switch (category.toLowerCase()) {
    case 'shabbat':
    case 'holidays':
    case 'hanukkah':
      return '__shabbat_holidays';
    case 'non_prayer_songs':
    case 'camp_youth':
      return '__jewish_songs';
    default:
      return category.toLowerCase();
  }
}

/// Category screens that show sub-headings ([prayerCategorySubsectionKeys]) before prayer rows.
bool prayerCategoryBucketUsesSubsections(String bucketKey) {
  return bucketKey == '__shabbat_holidays' || bucketKey == '__jewish_songs';
}

/// Ordered metadata `category` keys for sub-headings inside [bucketKey] (Shabbat & Holidays, Jewish Songs).
List<String> prayerCategorySubsectionKeys(String bucketKey) {
  switch (bucketKey) {
    case '__shabbat_holidays':
      return const <String>['shabbat', 'holidays', 'hanukkah'];
    case '__jewish_songs':
      return const <String>['non_prayer_songs', 'camp_youth'];
    default:
      return const <String>[];
  }
}

/// User-facing subsection title for a metadata [category] key (or `__other` for misc. in that bucket).
String prayerCategorySubsectionDisplayName(String subsectionKey) {
  switch (subsectionKey.toLowerCase()) {
    case 'shabbat':
      return 'Shabbat';
    case 'holidays':
      return 'Holidays';
    case 'hanukkah':
      return 'Hanukkah';
    case 'non_prayer_songs':
      return 'Songs';
    case 'camp_youth':
      return 'Camp & youth';
    case '__other':
      return 'Other';
    default:
      return subsectionKey;
  }
}

/// Groups prayers already filtered to [bucketKey] into subsection lists (fixed order; unknown keys → `__other`).
List<MapEntry<String, List<PrayerListItem>>> groupPrayersByBucketSubsections(
  List<PrayerListItem> items,
  String bucketKey,
) {
  final List<String> ordered = prayerCategorySubsectionKeys(bucketKey);
  if (ordered.isEmpty) {
    return <MapEntry<String, List<PrayerListItem>>>[
      MapEntry<String, List<PrayerListItem>>('', items),
    ];
  }
  final Map<String, List<PrayerListItem>> map = <String, List<PrayerListItem>>{
    for (final String k in ordered) k: <PrayerListItem>[],
  };
  final List<PrayerListItem> other = <PrayerListItem>[];
  for (final PrayerListItem p in items) {
    final String? raw = p.category?.toLowerCase();
    if (raw != null && map.containsKey(raw)) {
      map[raw]!.add(p);
    } else {
      other.add(p);
    }
  }
  final List<MapEntry<String, List<PrayerListItem>>> result =
      <MapEntry<String, List<PrayerListItem>>>[];
  for (final String k in ordered) {
    final List<PrayerListItem> list = map[k]!;
    if (list.isNotEmpty) {
      result.add(MapEntry<String, List<PrayerListItem>>(k, list));
    }
  }
  if (other.isNotEmpty) {
    result.add(MapEntry<String, List<PrayerListItem>>('__other', other));
  }
  return result;
}

/// Section title for the prayer list (bucket key from [prayerCategoryBucketKey] or raw metadata).
String prayerCategoryDisplayName(String? category) {
  if (category == null || category.isEmpty) return 'Prayers';
  switch (category.toLowerCase()) {
    case '__shabbat_holidays':
    case 'shabbat':
    case 'holidays':
    case 'hanukkah':
      return 'Shabbat & Holidays';
    case '__jewish_songs':
    case 'non_prayer_songs':
    case 'camp_youth':
      return 'Jewish Songs';
    case 'synagogue':
      return 'Synagogue Prayers';
    case 'home_life':
      return 'Life Events & Family';
    case 'daily':
      return 'Daily Prayers';
    case 'uncategorized':
      return 'Uncategorized';
    default:
      return category;
  }
}

/// List entry from assets/audio/index.json
class PrayerListItem {
  const PrayerListItem({
    required this.id,
    this.title,
    this.titleHebrew,
    this.category,
    this.recordings,
    this.difficulty,
  });

  final String id;
  final String? title;
  final String? titleHebrew;

  /// Content filename; always "words.json" in prayer-first layout.
  String get file => 'words.json';

  /// Optional: category key for grouping (e.g. "synagogue", "home_life", "camp_youth").
  final String? category;

  /// Optional: recording IDs (audio versions) for this prayer. When set, only these are offered.
  final List<String>? recordings;

  /// Optional: difficulty level (L1–L4) for difficulty-based practice hints.
  final String? difficulty;

  static PrayerListItem fromJson(Map<String, dynamic> json) {
    final raw = json['recordings'] ?? json['versions'];
    final List<String>? list = raw is List<dynamic>
        ? raw.map((e) => e.toString()).toList()
        : null;
    return PrayerListItem(
      id: json['id'] as String,
      title: json['title_en'] as String?,
      titleHebrew: json['title_he'] as String?,
      category: json['category'] as String?,
      recordings: list?.isEmpty == true ? null : list,
      difficulty: json['difficulty'] as String?,
    );
  }
}

/// One audio recording for a prayer. If a prayer has multiple, user can choose.
class RecordingOption {
  const RecordingOption({required this.id, required this.name, this.audio});

  final String id;
  final String name;

  /// Asset filename (e.g. audio.mp3). If null, no audio for this recording.
  final String? audio;

  /// Display label: folder name when id is a path (e.g. common/shema/dave_wa_1_v1 → dave_wa_1_v1), else name.
  String get displayLabel {
    if (id.contains('/')) {
      return id.split('/').last;
    }
    return name;
  }

  static RecordingOption fromJson(Map<String, dynamic> json) {
    return RecordingOption(
      id: json['id'] as String,
      name: json['name'] as String,
      audio: json['audio'] as String?,
    );
  }
}

/// Word with timing and optional translation/transliteration (from prayer JSON words array)
class WordSegment {
  const WordSegment({
    required this.word,
    required this.start,
    required this.end,
    this.translation,
    this.transliteration,
  });

  final String word;
  final double start;
  final double end;
  final String? translation;
  final String? transliteration;

  static WordSegment fromJson(Map<String, dynamic> json) {
    return WordSegment(
      word: json['word'] as String,
      start: (json['start'] as num).toDouble(),
      end: (json['end'] as num).toDouble(),
      translation: json['translation'] as String?,
      transliteration: json['transliteration'] as String?,
    );
  }
}

/// Full prayer content from assets/prayers/{id}.json
class PrayerContent {
  const PrayerContent({
    required this.id,
    required this.title,
    required this.titleHebrew,
    this.description,
    required this.text,
    this.lines,
    required this.sentences,
    this.sentenceEndWordIndices,
    required this.words,
    this.audio,
    this.recordings,
    this.audioOffsetSeconds = 0,
    this.performerName,
    this.audioLicense,
    this.textLicense,
    this.attribution,
  });

  final String id;
  final String title;
  final String titleHebrew;
  final String? description;
  final String text;

  /// When present, display text line by line for readability.
  final List<String>? lines;
  final List<String> sentences;

  /// 0-based index of last word of each sentence. E.g. [5, 11, 18] = sentence 0 ends at word 5.
  final List<int>? sentenceEndWordIndices;
  final List<WordSegment> words;

  /// Single audio file (legacy). Ignored if [recordings] is non-null.
  final String? audio;

  /// Multiple recordings; user picks one.
  final List<RecordingOption>? recordings;

  /// Seconds to add to playback position before matching to word timestamps (fixes sync).
  final double audioOffsetSeconds;

  /// Performer/reciter name (from doc JSON).
  final String? performerName;

  /// Audio license (e.g. CC-BY). From doc JSON.
  final String? audioLicense;

  /// Text license. From doc JSON.
  final String? textLicense;

  /// Sponsor/attribution line. From doc JSON.
  final String? attribution;

  /// Resolves which audio file to use. [selectedRecordingId] if non-null and has audio;
  /// otherwise first recording in [priorityOrder] that has audio; otherwise first recording with audio.
  String? resolveAudioFile(
    String? selectedRecordingId,
    List<String> priorityOrder,
  ) {
    if (recordings != null && recordings!.isNotEmpty) {
      // 1. Try selected recording if specified
      if (selectedRecordingId != null) {
        for (final v in recordings!) {
          if (v.id == selectedRecordingId &&
              v.audio != null &&
              v.audio!.isNotEmpty) {
            return v.audio;
          }
        }
      }
      // 2. Try priority order
      for (final id in priorityOrder) {
        for (final v in recordings!) {
          if (v.id == id && v.audio != null && v.audio!.isNotEmpty) {
            return v.audio;
          }
        }
      }
      // 3. Fallback: any recording with audio
      for (final v in recordings!) {
        if (v.audio != null && v.audio!.isNotEmpty) return v.audio;
      }
      return null;
    }
    return audio;
  }

  /// Word index that ends the given sentence (0-based). Returns -1 if unknown.
  int sentenceEndWordIndex(int sentenceIndex) {
    if (sentenceEndWordIndices != null &&
        sentenceIndex >= 0 &&
        sentenceIndex < sentenceEndWordIndices!.length) {
      return sentenceEndWordIndices![sentenceIndex];
    }
    if (sentenceIndex >= 0 &&
        sentenceIndex < sentences.length &&
        words.isNotEmpty) {
      final end =
          ((sentenceIndex + 1) * words.length / sentences.length).ceil() - 1;
      return end.clamp(0, words.length - 1);
    }
    return -1;
  }

  static PrayerContent fromJson(Map<String, dynamic> json) {
    final wordsList = json['words'] as List<dynamic>? ?? [];
    final sentenceEnd = json['sentenceEndWordIndices'] as List<dynamic>?;
    return PrayerContent(
      id: json['id'] as String,
      title: json['title'] as String,
      titleHebrew: json['titleHebrew'] as String,
      description: json['description'] as String?,
      text: json['text'] as String,
      lines: null,
      sentences:
          (json['sentences'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      sentenceEndWordIndices: sentenceEnd?.map((e) => e as int).toList(),
      words: wordsList
          .map((e) => WordSegment.fromJson(e as Map<String, dynamic>))
          .toList(),
      audio: json['audio'] as String?,
      recordings:
          ((json['recordings'] ?? json['versions'] ?? json['performers'])
                  as List<dynamic>?)
              ?.map((e) => RecordingOption.fromJson(e as Map<String, dynamic>))
              .toList(),
      audioOffsetSeconds: (json['audioOffsetSeconds'] as num?)?.toDouble() ?? 0,
      performerName: json['performerName'] as String?,
      audioLicense: json['audioLicense'] as String?,
      textLicense: json['textLicense'] as String?,
      attribution: json['attribution'] as String?,
    );
  }

  /// Build PrayerContent from a words-only JSON array.
  static PrayerContent fromWordsList(
    List<dynamic> wordsList, {
    required String id,
    required String title,
    String titleHebrew = '',
  }) {
    final words = wordsList
        .map((e) => WordSegment.fromJson(e as Map<String, dynamic>))
        .toList();
    final text = words.map((w) => w.word).join(' ');
    final sentences = text.isNotEmpty ? [text] : <String>[];
    final sentenceEndWordIndices = words.isEmpty
        ? <int>[]
        : <int>[words.length - 1];
    return PrayerContent(
      id: id,
      title: title,
      titleHebrew: titleHebrew,
      description: null,
      text: text,
      sentences: sentences,
      sentenceEndWordIndices: sentenceEndWordIndices,
      words: words,
      audio: 'audio.mp3',
      recordings: [RecordingOption(id: id, name: title, audio: 'audio.mp3')],
      audioOffsetSeconds: 0,
      performerName: null,
      audioLicense: null,
      textLicense: null,
      attribution: null,
    );
  }
}
