import 'models.dart';

/// Countries offered by the optional "artist country" filter.
/// Codes are ISO 3166-1 alpha-2, as used by MusicBrainz.
const kCountries = <Country>[
  Country('LB', 'Lebanon', 'لبنان'),
  Country('EG', 'Egypt', 'مصر'),
  Country('SY', 'Syria', 'سوريا'),
  Country('JO', 'Jordan', 'الأردن'),
  Country('PS', 'Palestine', 'فلسطين'),
  Country('IQ', 'Iraq', 'العراق'),
  Country('SA', 'Saudi Arabia', 'السعودية'),
  Country('AE', 'United Arab Emirates', 'الإمارات'),
  Country('KW', 'Kuwait', 'الكويت'),
  Country('MA', 'Morocco', 'المغرب'),
  Country('DZ', 'Algeria', 'الجزائر'),
  Country('TN', 'Tunisia', 'تونس'),
  Country('US', 'United States', 'الولايات المتحدة'),
  Country('GB', 'United Kingdom', 'المملكة المتحدة'),
  Country('AU', 'Australia', 'أستراليا'),
  Country('CA', 'Canada', 'كندا'),
  Country('FR', 'France', 'فرنسا'),
  Country('DE', 'Germany', 'ألمانيا'),
];

Country? countryByCode(String? code) {
  if (code == null) return null;
  for (final c in kCountries) {
    if (c.code == code) return c;
  }
  return null;
}
