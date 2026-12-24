import 'package:flutter_test/flutter_test.dart';
import 'package:vela/core/xtream_client.dart';
import 'package:vela/models/models.dart';

void main() {
  const account = XtreamAccount(server: 'http://host:8080', username: 'user name', password: 'p@ss/word');

  test('VOD/series URL builders encode credentials and sanitize container', () {
    expect(
      XtreamClient.vodStreamUrl(account, '201', containerExtension: 'MP4'),
      'http://host:8080/movie/user%20name/p%40ss%2Fword/201.mp4',
    );
    expect(
      XtreamClient.seriesEpisodeUrl(account, '402', containerExtension: 'mkv'),
      'http://host:8080/series/user%20name/p%40ss%2Fword/402.mkv',
    );
    expect(XtreamClient.normalizeContainer(''), 'mp4');
    expect(XtreamClient.normalizeContainer('../../evil'), 'mp4');
    expect(XtreamClient.normalizeContainer('WEBM'), 'webm');
    expect(
      XtreamClient.apiUri(account, action: 'get_series_info', extra: {'series_id': '301'}).queryParameters,
      containsPair('series_id', '301'),
    );
  });

  test('parseCategories handles lists, maps, duplicates and invalid rows', () {
    expect(XtreamClient.parseCategories('nope'), isEmpty);
    final cats = XtreamClient.parseCategories([
      {'category_id': '1', 'category_name': 'Films'},
      {'category_id': '1', 'category_name': 'Duplicate'},
      {'category_id': '', 'category_name': 'No id'},
      'bad',
      {'category_id': 2, 'category_name': ' Sci-Fi '},
    ]);
    expect(cats.map((c) => '${c.id}:${c.name}').toList(), ['1:Films', '2:Sci-Fi']);
    expect(XtreamClient.parseCategories({'categories': [{'category_id': '3', 'category_name': 'Shows'}]}).single.name, 'Shows');
  });

  test('parseVodItems maps fields, filters icons and skips invalid rows', () {
    final items = XtreamClient.parseVodItems([
      {
        'stream_id': 201,
        'name': 'The Quiet Orbit',
        'stream_icon': 'https://cdn.example/orbit.jpg',
        'category_id': '1',
        'rating': '8.1',
        'container_extension': 'mp4',
      },
      {'stream_id': '202', 'name': 'Ember Coast', 'stream_icon': 'not a url', 'container_extension': 'MKV'},
      {'stream_id': '202', 'name': 'Duplicate'},
      {'stream_id': '', 'name': 'No id'},
      {'stream_id': '203', 'name': ''},
    ]);
    expect(items, hasLength(2));
    final first = items.first;
    expect(first.streamId, '201');
    expect(first.name, 'The Quiet Orbit');
    expect(first.icon, 'https://cdn.example/orbit.jpg');
    expect(first.categoryId, '1');
    expect(first.rating, '8.1');
    expect(first.containerExtension, 'mp4');
    expect(items[1].icon, isNull);
    expect(items[1].containerExtension, 'mkv');
    expect(XtreamClient.parseVodItems({'vod_streams': []}), isEmpty);
  });

  test('parseSeries supports cover fallback, plot and duplicates', () {
    final series = XtreamClient.parseSeries([
      {'series_id': 301, 'name': 'Vela Test Show', 'cover': 'https://cdn.example/show.jpg', 'category_id': '10', 'rating': '8.0', 'plot': 'A plot'},
      {'series_id': '302', 'name': 'No Cover', 'stream_icon': 'https://cdn.example/alt.jpg'},
      {'series_id': '301', 'name': 'Duplicate'},
      {'series_id': '', 'name': 'No id'},
    ]);
    expect(series, hasLength(2));
    expect(series.first.seriesId, '301');
    expect(series.first.cover, 'https://cdn.example/show.jpg');
    expect(series.first.plot, 'A plot');
    expect(series[1].cover, 'https://cdn.example/alt.jpg');
    expect(XtreamClient.parseSeries({'series': 'bad'}), isEmpty);
  });

  test('parseSeriesEpisodes flattens, sorts by season/episode and fills defaults', () {
    final episodes = XtreamClient.parseSeriesEpisodes({
      'episodes': {
        '2': [
          {'id': '403', 'episode_num': 1, 'title': 'Season Two Premiere', 'container_extension': 'mp4'},
        ],
        '1': [
          {'id': '402', 'episode_num': 2, 'title': 'Second Signal', 'container_extension': 'mkv', 'rating': '7.8'},
          {'episode_id': '401', 'episode_num': '1', 'title': '', 'container_extension': '../../evil'},
          {'id': '401', 'episode_num': 9, 'title': 'Duplicate id'},
          {'id': '', 'episode_num': 3, 'title': 'No id'},
        ],
      },
    });
    expect(episodes.map((e) => e.id).toList(), ['401', '402', '403']);
    expect(episodes[0].code, 'S01E01');
    expect(episodes[0].title, 'Episode 1');
    expect(episodes[0].containerExtension, 'mp4');
    expect(episodes[1].code, 'S01E02');
    expect(episodes[1].rating, '7.8');
    expect(episodes[1].containerExtension, 'mkv');
    expect(episodes[2].season, 2);
    expect(episodes[2].code, 'S02E01');
    expect(XtreamClient.parseSeriesEpisodes({'episodes': []}), isEmpty);
    expect(XtreamClient.parseSeriesEpisodes(null), isEmpty);
  });
}
