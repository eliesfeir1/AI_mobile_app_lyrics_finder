import 'models.dart';

/// Small curated list used for instant suggestions (empty query) and for the
/// worship category. Country data for typed queries comes from MusicBrainz.
const kPopularArtists = <Artist>[
  Artist(name: 'Fairuz', countryCode: 'LB'),
  Artist(name: 'Melhem Barakat', countryCode: 'LB'),
  Artist(name: 'Majida El Roumi', countryCode: 'LB'),
  Artist(name: 'Wael Kfoury', countryCode: 'LB'),
  Artist(name: 'Nancy Ajram', countryCode: 'LB'),
  Artist(name: 'Amr Diab', countryCode: 'EG'),
  Artist(name: 'Umm Kulthum', countryCode: 'EG'),
  Artist(name: 'Sherine', countryCode: 'EG'),
  Artist(name: 'Kadim Al Sahir', countryCode: 'IQ'),
  Artist(name: 'Assala Nasri', countryCode: 'SY'),
  Artist(name: 'Mohammed Abdu', countryCode: 'SA'),
  Artist(name: 'Fadl Shaker', countryCode: 'LB'),
  Artist(name: 'Cheb Khaled', countryCode: 'DZ'),
  Artist(name: 'Adele', countryCode: 'GB'),
  Artist(name: 'Ed Sheeran', countryCode: 'GB'),
  Artist(name: 'Coldplay', countryCode: 'GB'),
  Artist(name: 'Taylor Swift', countryCode: 'US'),
  Artist(name: 'Hillsong United', countryCode: 'AU', worship: true),
  Artist(name: 'Hillsong Worship', countryCode: 'AU', worship: true),
  Artist(name: 'Elevation Worship', countryCode: 'US', worship: true),
  Artist(name: 'Bethel Music', countryCode: 'US', worship: true),
  Artist(name: 'Chris Tomlin', countryCode: 'US', worship: true),
  Artist(name: 'Maverick City Music', countryCode: 'US', worship: true),
  Artist(name: 'Matt Redman', countryCode: 'GB', worship: true),
];

/// Curated artists filtered by category/country/query.
List<Artist> curatedArtists({
  String? countryCode,
  bool? worship,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  return kPopularArtists.where((a) {
    if (countryCode != null && a.countryCode != countryCode) return false;
    if (worship != null && a.worship != worship) return false;
    if (q.isNotEmpty && !a.name.toLowerCase().contains(q)) return false;
    return true;
  }).toList();
}
