class FramedMovie {
  const FramedMovie({
    required this.id,
    required this.title,
    required this.year,
    required this.director,
    required this.country,
    required this.genre,
    required this.tagline,
    required this.overview,
    required this.voteAverage,
    required this.frameUrls,
    required this.options,
    required this.source,
    this.posterUrl,
  });

  final String id;
  final String title;
  final int year;
  final String director;
  final String country;
  final String genre;
  final String tagline;
  final String overview;
  final double voteAverage;
  final List<String> frameUrls;
  final List<String> options;
  final String source; // 'tmdb' | 'curated'
  final String? posterUrl;

  factory FramedMovie.fromCuratedJson(Map<String, dynamic> json) => FramedMovie(
        id: json['id'].toString(),
        title: json['title'] as String,
        year: (json['year'] as num).toInt(),
        director: json['director'] as String,
        country: json['country'] as String,
        genre: json['genre'] as String,
        tagline: json['tagline'] as String? ?? '',
        overview: json['overview'] as String? ?? '',
        voteAverage: (json['voteAverage'] as num?)?.toDouble() ?? 0.0,
        frameUrls:
            (json['frameUrls'] as List<dynamic>? ?? const []).cast<String>(),
        options:
            (json['options'] as List<dynamic>? ?? const []).cast<String>(),
        source: 'curated',
        posterUrl: json['posterUrl'] as String?,
      );
}
