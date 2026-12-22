import 'package:flutter_test/flutter_test.dart';
import 'package:kolenu/models/prayer.dart';

void main() {
  group('PrayerListItem', () {
    test('fromJson parses required fields', () {
      final json = {
        'id': 'shema',
        'title_en': 'Shema',
        'title_he': 'שְׁמַע יִשְׂרָאֵל',
        'difficulty': 'L1',
      };
      final item = PrayerListItem.fromJson(json);
      expect(item.id, 'shema');
      expect(item.title, 'Shema');
      expect(item.titleHebrew, 'שְׁמַע יִשְׂרָאֵל');
      expect(
        item.file,
        'words.json',
      ); // prayer-first layout always uses words.json
      expect(item.difficulty, 'L1');
    });

    test('fromJson accepts optional title_en and title_he', () {
      final json = {'id': 'shema', 'category': 'daily'};
      final item = PrayerListItem.fromJson(json);
      expect(item.id, 'shema');
      expect(item.title, isNull);
      expect(item.titleHebrew, isNull);
    });
  });

  group('WordSegment', () {
    test('fromJson parses word and timestamps', () {
      final json = {
        'word': 'שְׁמַע',
        'start': 0.0,
        'end': 1.053,
        'translation': 'Hear',
      };
      final w = WordSegment.fromJson(json);
      expect(w.word, 'שְׁמַע');
      expect(w.start, 0.0);
      expect(w.end, 1.053);
      expect(w.translation, 'Hear');
    });

    test('fromJson accepts int for start/end', () {
      final json = {'word': 'אֶחָד', 'start': 5, 'end': 6};
      final w = WordSegment.fromJson(json);
      expect(w.start, 5.0);
      expect(w.end, 6.0);
      expect(w.translation, isNull);
    });
  });

  group('PrayerContent', () {
    test('fromJson parses full content with sentenceEndWordIndices', () {
      final json = {
        'id': 'shema',
        'title': 'Shema',
        'titleHebrew': 'שְׁמַע',
        'text': 'שְׁמַע יִשְׂרָאֵל',
        'sentences': ['שְׁמַע יִשְׂרָאֵל'],
        'sentenceEndWordIndices': [5, 11, 18],
        'words': [
          {'word': 'שְׁמַע', 'start': 0, 'end': 1, 'translation': 'Hear'},
        ],
        'audio': 'shema.mp3',
      };
      final content = PrayerContent.fromJson(json);
      expect(content.id, 'shema');
      expect(content.sentences.length, 1);
      expect(content.sentenceEndWordIndices, [5, 11, 18]);
      expect(content.words.length, 1);
      expect(content.words.first.word, 'שְׁמַע');
      expect(content.audio, 'shema.mp3');
    });

    test('sentenceEndWordIndex uses indices when present', () {
      final content = PrayerContent(
        id: 'x',
        title: 'X',
        titleHebrew: 'x',
        text: 'x',
        lines: null,
        sentences: ['a', 'b', 'c'],
        sentenceEndWordIndices: [5, 11, 18],
        words: List.generate(
          19,
          (i) => WordSegment(word: '$i', start: 0, end: 1),
        ),
      );
      expect(content.sentenceEndWordIndex(0), 5);
      expect(content.sentenceEndWordIndex(1), 11);
      expect(content.sentenceEndWordIndex(2), 18);
      expect(content.sentenceEndWordIndex(-1), -1);
      expect(content.sentenceEndWordIndex(10), -1);
    });

    test('sentenceEndWordIndex fallback when indices null', () {
      final content = PrayerContent(
        id: 'x',
        title: 'X',
        titleHebrew: 'x',
        text: 'x',
        lines: null,
        sentences: ['a', 'b'],
        sentenceEndWordIndices: null,
        words: List.generate(
          10,
          (i) => WordSegment(word: '$i', start: 0, end: 1),
        ),
      );
      expect(content.sentenceEndWordIndex(0), 4);
      expect(content.sentenceEndWordIndex(1), 9);
    });
  });

  group('Category buckets and subsections', () {
    test('prayerCategoryBucketUsesSubsections marks combined buckets', () {
      expect(prayerCategoryBucketUsesSubsections('__shabbat_holidays'), isTrue);
      expect(prayerCategoryBucketUsesSubsections('__jewish_songs'), isTrue);
      expect(prayerCategoryBucketUsesSubsections('daily'), isFalse);
    });

    test('groupPrayersByBucketSubsections orders Shabbat & Holidays keys', () {
      final List<PrayerListItem> items = <PrayerListItem>[
        const PrayerListItem(id: 'h', category: 'hanukkah'),
        const PrayerListItem(id: 's', category: 'shabbat'),
        const PrayerListItem(id: 'y', category: 'holidays'),
      ];
      final List<MapEntry<String, List<PrayerListItem>>> g =
          groupPrayersByBucketSubsections(items, '__shabbat_holidays');
      expect(
        g.map((MapEntry<String, List<PrayerListItem>> e) => e.key).toList(),
        <String>['shabbat', 'holidays', 'hanukkah'],
      );
      expect(g[0].value.single.id, 's');
      expect(g[1].value.single.id, 'y');
      expect(g[2].value.single.id, 'h');
    });

    test('groupPrayersByBucketSubsections orders Jewish Songs keys', () {
      final List<PrayerListItem> items = <PrayerListItem>[
        const PrayerListItem(id: 'c', category: 'camp_youth'),
        const PrayerListItem(id: 'n', category: 'non_prayer_songs'),
      ];
      final List<MapEntry<String, List<PrayerListItem>>> g =
          groupPrayersByBucketSubsections(items, '__jewish_songs');
      expect(
        g.map((MapEntry<String, List<PrayerListItem>> e) => e.key).toList(),
        <String>['non_prayer_songs', 'camp_youth'],
      );
      expect(g[0].value.single.id, 'n');
      expect(g[1].value.single.id, 'c');
    });

    test('misc metadata in bucket becomes __other last', () {
      final List<PrayerListItem> items = <PrayerListItem>[
        const PrayerListItem(id: 's', category: 'shabbat'),
        const PrayerListItem(id: 'bad', category: 'typo'),
      ];
      final List<MapEntry<String, List<PrayerListItem>>> g =
          groupPrayersByBucketSubsections(items, '__shabbat_holidays');
      expect(g.last.key, '__other');
      expect(g.last.value.single.id, 'bad');
    });
  });
}
