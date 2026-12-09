import 'package:material_ui/material_ui.dart';

enum PlayMode {
  random,
  friendCreate,
  solo,
}

class CinemaCategory {
  const CinemaCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.isCountry = false,
    this.shortCode,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isCountry;
  final String? shortCode;

  static const countriesEntryId = 'countries_group';
  static const countriesMixedId = 'countries_mixed';
  static const quotesId = 'quotes';

  static const quotesCategory = CinemaCategory(
    id: quotesId,
    title: 'Replikler',
    subtitle: 'Unutulmaz sahne diyalogları',
    icon: Icons.format_quote_rounded,
    color: Color(0xFF2DD4BF),
    shortCode: 'RP',
  );

  static const primaryCategories = <CinemaCategory>[
    CinemaCategory(
      id: 'general',
      title: 'Genel Sinema',
      subtitle: 'Perdenin büyülü dünyası',
      icon: Icons.local_movies_rounded,
      color: Color(0xFFE11D48),
      shortCode: '01',
    ),
    CinemaCategory(
      id: 'directors',
      title: 'Yönetmenler',
      subtitle: 'Kameranın arkasındaki zihinler',
      icon: Icons.movie_creation_rounded,
      color: Color(0xFF8B74E8),
      shortCode: '02',
    ),
    CinemaCategory(
      id: 'oscars',
      title: 'Oscar Ödülleri',
      subtitle: 'Akademi tarihinden unutulmazlar',
      icon: Icons.emoji_events_rounded,
      color: Color(0xFFD6A84F),
      shortCode: '03',
    ),
    CinemaCategory(
      id: 'mixed',
      title: 'Karışık',
      subtitle: 'Her perdeden biraz',
      icon: Icons.shuffle_rounded,
      color: Color(0xFFEC4899),
      shortCode: '04',
    ),
  ];

  static const countriesGroup = CinemaCategory(
    id: countriesEntryId,
    title: 'Ülke Sinemaları',
    subtitle: '12 farklı ülke ve karma seçki',
    icon: Icons.public_rounded,
    color: Color(0xFF38BDF8),
    shortCode: '12',
  );

  static const countriesMixed = CinemaCategory(
    id: countriesMixedId,
    title: 'Tüm Ülkeler (Karışık)',
    subtitle: 'Dünya sinemalarından karma seçki',
    icon: Icons.public_rounded,
    color: Color(0xFF38BDF8),
    shortCode: 'ALL',
  );

  static const countryCategories = <CinemaCategory>[
    CinemaCategory(
      id: 'turkish',
      title: 'Türk Sineması',
      subtitle: 'Yeşilçam’dan günümüze',
      icon: Icons.theaters_rounded,
      color: Color(0xFF34D399),
      isCountry: true,
      shortCode: 'TR',
    ),
    CinemaCategory(
      id: 'iranian',
      title: 'İran Sineması',
      subtitle: 'Şiirsel anlatılar, güçlü hikâyeler',
      icon: Icons.camera_alt_rounded,
      color: Color(0xFF38BDF8),
      isCountry: true,
      shortCode: 'IR',
    ),
    CinemaCategory(
      id: 'japanese',
      title: 'Japon Sineması',
      subtitle: 'Kurosawa’dan Studio Ghibli’ye',
      icon: Icons.movie_filter_rounded,
      color: Color(0xFFF43F5E),
      isCountry: true,
      shortCode: 'JP',
    ),
    CinemaCategory(
      id: 'korean',
      title: 'Güney Kore Sineması',
      subtitle: 'Yeni dalga ve kült filmler',
      icon: Icons.movie_filter_rounded,
      color: Color(0xFF2DD4BF),
      isCountry: true,
      shortCode: 'KR',
    ),
    CinemaCategory(
      id: 'indian',
      title: 'Hint Sineması',
      subtitle: 'Bollywood’dan bağımsız sinemaya',
      icon: Icons.theaters_rounded,
      color: Color(0xFFF59E0B),
      isCountry: true,
      shortCode: 'IN',
    ),
    CinemaCategory(
      id: 'french',
      title: 'Fransız Sineması',
      subtitle: 'Yeni Dalga ve ötesi',
      icon: Icons.camera_alt_rounded,
      color: Color(0xFF60A5FA),
      isCountry: true,
      shortCode: 'FR',
    ),
    CinemaCategory(
      id: 'italian',
      title: 'İtalyan Sineması',
      subtitle: 'Yeni Gerçekçilik ve ustalar',
      icon: Icons.theaters_rounded,
      color: Color(0xFF4ADE80),
      isCountry: true,
      shortCode: 'IT',
    ),
    CinemaCategory(
      id: 'german',
      title: 'Alman Sineması',
      subtitle: 'Dışavurumculuktan günümüze',
      icon: Icons.movie_creation_rounded,
      color: Color(0xFFA78BFA),
      isCountry: true,
      shortCode: 'DE',
    ),
    CinemaCategory(
      id: 'mexican',
      title: 'Meksika Sineması',
      subtitle: 'Üç Amigo’dan yeni seslere',
      icon: Icons.local_movies_rounded,
      color: Color(0xFF10B981),
      isCountry: true,
      shortCode: 'MX',
    ),
    CinemaCategory(
      id: 'brazilian',
      title: 'Brezilya Sineması',
      subtitle: 'Cinema Novo ve çağdaş filmler',
      icon: Icons.camera_alt_rounded,
      color: Color(0xFF84CC16),
      isCountry: true,
      shortCode: 'BR',
    ),
    CinemaCategory(
      id: 'egyptian',
      title: 'Mısır Sineması',
      subtitle: 'Arap dünyasının klasiklerinden',
      icon: Icons.theaters_rounded,
      color: Color(0xFFEAB308),
      isCountry: true,
      shortCode: 'EG',
    ),
    CinemaCategory(
      id: 'chinese',
      title: 'Çin Sineması',
      subtitle: 'Beşinci Kuşak ve Hong Kong',
      icon: Icons.movie_filter_rounded,
      color: Color(0xFFEF4444),
      isCountry: true,
      shortCode: 'CN',
    ),
  ];

  static final Set<String> countryIds =
      countryCategories.map((category) => category.id).toSet();

  static const List<CinemaCategory> all = <CinemaCategory>[
    ...primaryCategories,
    quotesCategory,
    countriesMixed,
    ...countryCategories,
  ];

  static CinemaCategory byId(String id) => all.firstWhere(
        (category) => category.id == id,
        orElse: () => primaryCategories.first,
      );
}
