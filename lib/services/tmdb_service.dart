import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../models/framed_movie.dart';

class TmdbService {
  TmdbService._();

  static const String _envApiKey = String.fromEnvironment('TMDB_API_KEY');
  static const String _defaultApiKey = '100fa30f2671ca3dfc5b068746d87daf';
  static String? _runtimeApiKey;

  static String get effectiveApiKey {
    final runtime = _runtimeApiKey?.trim() ?? '';
    if (runtime.isNotEmpty) return runtime;
    final env = _envApiKey.trim();
    if (env.isNotEmpty) return env;
    return _defaultApiKey;
  }

  static bool get hasApiKey => effectiveApiKey.isNotEmpty;

  static void setRuntimeApiKey(String? key) {
    final trimmed = key?.trim() ?? '';
    _runtimeApiKey = trimmed.isEmpty ? null : trimmed;
  }

  static Future<bool> validateApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return false;
    try {
      final uri = Uri.https(
        'api.themoviedb.org',
        '/3/configuration',
        {'api_key': trimmed},
      );
      final response =
          await http.get(uri).timeout(const Duration(seconds: 8));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<List<FramedMovie>> fetchFramedMovies({int count = 5}) async {
    if (hasApiKey) {
      try {
        final tmdb = await _fetchFromTmdb(effectiveApiKey, count: count);
        if (tmdb.isNotEmpty) return tmdb;
      } catch (_) {
        // Fall back seamlessly to curated cinema archive if TMDB fails.
      }
    }
    return _loadCurated(count: count);
  }

  static Future<List<FramedMovie>> _loadCurated({int count = 5}) async {
    final raw = await rootBundle.loadString('lib/data/framed_movies.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    final rng = Random.secure();
    final items = decoded
        .map((e) => FramedMovie.fromCuratedJson(e as Map<String, dynamic>))
        .toList()
      ..shuffle(rng);

    return items.take(count).map((movie) {
      final opts = movie.options.toList()..shuffle(rng);
      return FramedMovie(
        id: movie.id,
        title: movie.title,
        year: movie.year,
        director: movie.director,
        country: movie.country,
        genre: movie.genre,
        tagline: movie.tagline,
        overview: movie.overview,
        voteAverage: movie.voteAverage,
        frameUrls: movie.frameUrls,
        options: opts,
        source: 'curated',
        posterUrl: movie.posterUrl,
      );
    }).toList(growable: false);
  }

  static Future<List<FramedMovie>> _fetchFromTmdb(
    String apiKey, {
    int count = 5,
  }) async {
    final rng = Random.secure();
    final page = rng.nextInt(5) + 1;
    final listUri = Uri.https(
      'api.themoviedb.org',
      '/3/movie/top_rated',
      {
        'api_key': apiKey,
        'language': 'tr-TR',
        'page': '$page',
      },
    );
    final listRes =
        await http.get(listUri).timeout(const Duration(seconds: 10));
    if (listRes.statusCode != 200) {
      throw StateError('TMDB API HTTP ${listRes.statusCode}');
    }

    final decoded = jsonDecode(listRes.body) as Map<String, dynamic>;
    final results = (decoded['results'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .where((m) =>
            m['backdrop_path'] != null &&
            (m['title'] as String? ?? '').isNotEmpty)
        .toList();
    if (results.length < 4) return const [];

    results.shuffle(rng);
    final selected = results.take(count).toList();
    final allTitles =
        results.map((m) => m['title'].toString()).toSet().toList();

    final movies = <FramedMovie>[];
    for (final raw in selected) {
      final id = raw['id'] as int;
      final title = raw['title'].toString();
      final releaseDate = raw['release_date']?.toString() ?? '';
      final year = int.tryParse(
            releaseDate.length >= 4 ? releaseDate.substring(0, 4) : '',
          ) ??
          0;
      final overview = raw['overview']?.toString() ?? '';
      final vote = (raw['vote_average'] as num?)?.toDouble() ?? 0.0;
      final defaultBackdrop =
          'https://image.tmdb.org/t/p/w780${raw['backdrop_path']}';
      final posterUrl = raw['poster_path'] != null
          ? 'https://image.tmdb.org/t/p/w500${raw['poster_path']}'
          : null;

      var frameUrls = <String>[defaultBackdrop];
      var director = 'Bilinmiyor';
      var genre = 'Sinema';
      var country = '';
      var tagline = '';

      try {
        final detailUri = Uri.https(
          'api.themoviedb.org',
          '/3/movie/$id',
          {
            'api_key': apiKey,
            'language': 'tr-TR',
            'append_to_response': 'images,credits',
            'include_image_language': 'null,en',
          },
        );
        final detailRes =
            await http.get(detailUri).timeout(const Duration(seconds: 8));
        if (detailRes.statusCode == 200) {
          final detail = jsonDecode(detailRes.body) as Map<String, dynamic>;
          tagline = detail['tagline']?.toString() ?? '';

          final genres = (detail['genres'] as List<dynamic>? ?? const [])
              .map((g) => (g as Map<String, dynamic>)['name']?.toString() ?? '')
              .where((name) => name.isNotEmpty)
              .take(2)
              .toList();
          if (genres.isNotEmpty) genre = genres.join(' · ');

          final countries =
              (detail['production_countries'] as List<dynamic>? ?? const [])
                  .map((c) =>
                      (c as Map<String, dynamic>)['name']?.toString() ?? '')
                  .where((name) => name.isNotEmpty)
                  .toList();
          if (countries.isNotEmpty) country = countries.first;

          final images = detail['images'] as Map<String, dynamic>?;
          final backdrops = (images?['backdrops'] as List<dynamic>? ?? const [])
              .cast<Map<String, dynamic>>()
              .map((b) => 'https://image.tmdb.org/t/p/w780${b['file_path']}')
              .toList();
          if (backdrops.isNotEmpty) {
            frameUrls = backdrops.take(5).toList();
          }

          final credits = detail['credits'] as Map<String, dynamic>?;
          final crew = (credits?['crew'] as List<dynamic>? ?? const [])
              .cast<Map<String, dynamic>>();
          for (final member in crew) {
            if (member['job'] == 'Director') {
              director = member['name']?.toString() ?? director;
              break;
            }
          }
        }
      } catch (_) {}

      final distractors = allTitles.where((t) => t != title).toList()
        ..shuffle(rng);
      final options = <String>[title, ...distractors.take(3)]..shuffle(rng);

      movies.add(
        FramedMovie(
          id: '$id',
          title: title,
          year: year,
          director: director,
          country: country.isEmpty ? 'Dünya Sineması' : country,
          genre: genre,
          tagline: tagline,
          overview: overview,
          voteAverage: vote,
          frameUrls: frameUrls,
          options: options,
          source: 'tmdb',
          posterUrl: posterUrl,
        ),
      );
    }

    return movies;
  }
}
