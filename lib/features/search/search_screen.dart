import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/strings.dart';
import '../../data/countries.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';
import '../navigation.dart';

/// Home: search by artist or directly by song name, with an optional country
/// filter and a worship / pop category.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _debounce = Debouncer(const Duration(milliseconds: 450));
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final filters = ref.watch(searchFiltersProvider);
    final notifier = ref.read(searchFiltersProvider.notifier);
    final isSong = filters.mode == SearchMode.song;
    final country = countryByCode(filters.countryCode);
    final lang = s.code;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: ScreenTitle(s.t('findLyrics'))),
                  RoundIconButton(
                    icon: Icons.tune_rounded,
                    label: s.t('settings'),
                    onPressed: () => context.push('/settings'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Segmented(
                labels: [s.t('byArtist'), s.t('bySong')],
                index: isSong ? 1 : 0,
                onChanged: (i) => notifier.setMode(
                  i == 1 ? SearchMode.song : SearchMode.artist,
                ),
              ),
              const SizedBox(height: 20),
              PillField(
                controller: _controller,
                hint: isSong ? s.t('songHint') : s.t('searchArtist'),
                onChanged: (v) => _debounce.run(() => notifier.setQuery(v)),
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in [
                      (Category.all, s.t('all')),
                      (Category.worship, s.t('worship')),
                      (Category.pop, s.t('pop')),
                    ]) ...[
                      FilterPill(
                        label: entry.$2,
                        selected: filters.category == entry.$1,
                        onTap: () => notifier.setCategory(entry.$1),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _CountryRow(
                label: country?.name(lang) ?? s.t('anyCountry'),
                active: country != null,
                onTap: () => _pickCountry(context),
                onClear: country == null
                    ? null
                    : () => notifier.setCountry(null),
              ),
              const SizedBox(height: 20),
              SectionLabel(_listTitle(context, filters, country)),
              const SizedBox(height: 8),
              Expanded(
                child: isSong
                    ? _SongResults(query: filters.query)
                    : const _ArtistResults(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _listTitle(BuildContext context, SearchFilters f, Country? country) {
    final s = context.s;
    final async = f.mode == SearchMode.song
        ? ref.watch(songResultsProvider).value?.length
        : ref.watch(artistResultsProvider).value?.length;
    final n = '${async ?? 0}';
    final c = country?.name(s.code).toUpperCase() ?? '';
    if (f.mode == SearchMode.song) {
      return country == null
          ? s.t('songsAny', {'n': n})
          : s.t('songsFrom', {'c': c, 'n': n});
    }
    return country == null
        ? s.t('artistsAll', {'n': n})
        : s.t('artistsIn', {'c': c, 'n': n});
  }

  Future<void> _pickCountry(BuildContext context) async {
    final picked = await showModalBottomSheet<_CountryChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _CountrySheet(selected: ref.read(searchFiltersProvider).countryCode),
    );
    if (picked != null) {
      ref.read(searchFiltersProvider.notifier).setCountry(picked.code);
    }
  }
}

class _CountryChoice {
  const _CountryChoice(this.code);
  final String? code;
}

class _CountryRow extends StatelessWidget {
  const _CountryRow({
    required this.label,
    required this.active,
    required this.onTap,
    required this.onClear,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: context.s.t('artistCountry'),
            child: Material(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onTap,
                child: Container(
                  height: 68,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: active ? c.accent : c.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.public,
                        size: 24,
                        color: active ? c.accent : c.muted,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.s.t('artistCountry'),
                              style: TextStyle(fontSize: 12, color: c.muted),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: c.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.keyboard_arrow_down_rounded, color: c.muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (onClear != null) ...[
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: context.s.t('clearCountry'),
            child: Material(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onClear,
                child: Container(
                  width: 52,
                  height: 68,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: c.border),
                  ),
                  child: Icon(Icons.close_rounded, color: c.text),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.selected});
  final String? selected;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.s;
    final q = _q.trim().toLowerCase();
    final list = kCountries
        .where(
          (e) =>
              q.isEmpty || e.en.toLowerCase().contains(q) || e.ar.contains(q),
        )
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.78,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.muted.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.t('artistCountry').split(' · ').first,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: c.text,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      s.t('done'),
                      style: TextStyle(
                        color: c.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: PillField(
                hint: s.t('searchCountry'),
                height: 52,
                highlight: false,
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                children: [
                  _row(
                    context,
                    badge: const Icon(Icons.public, size: 18),
                    name: s.t('anyCountry'),
                    selected: widget.selected == null,
                    onTap: () =>
                        Navigator.of(context).pop(const _CountryChoice(null)),
                  ),
                  for (final e in list)
                    _row(
                      context,
                      badge: Text(
                        e.code,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: c.accent,
                        ),
                      ),
                      name: e.name(s.code),
                      secondary: s.isArabic ? e.en : e.ar,
                      selected: widget.selected == e.code,
                      onTap: () =>
                          Navigator.of(context).pop(_CountryChoice(e.code)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required Widget badge,
    required String name,
    String? secondary,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.border)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.surface2,
                borderRadius: BorderRadius.circular(8),
              ),
              child: badge,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(name, style: TextStyle(fontSize: 16, color: c.text)),
            ),
            if (secondary != null)
              Text(secondary, style: TextStyle(fontSize: 13, color: c.muted)),
            const SizedBox(width: 12),
            Icon(
              Icons.check_rounded,
              color: selected ? c.accent : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }
}

class _ArtistResults extends ConsumerWidget {
  const _ArtistResults();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = context.s;
    final async = ref.watch(artistResultsProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) =>
          ErrorState(onRetry: () => ref.invalidate(artistResultsProvider)),
      data: (artists) {
        if (artists.isEmpty) {
          return EmptyState(
            icon: Icons.person_search_rounded,
            title: s.t('noArtists'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: artists.length,
          itemBuilder: (context, i) {
            final a = artists[i];
            final country = countryByCode(a.countryCode);
            final meta = [
              if (country != null) country.name(s.code),
              if (a.worship) s.t('worship'),
            ].join(' · ');
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () =>
                  openArtist(context, ref, a.name, countryCode: a.countryCode),
              child: Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  children: [
                    ArtistAvatar(name: a.name, imageUrl: a.imageUrl),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: c.text,
                            ),
                          ),
                          if (meta.isNotEmpty)
                            Text(
                              meta,
                              style: TextStyle(fontSize: 13, color: c.muted),
                            ),
                        ],
                      ),
                    ),
                    if (a.countryCode != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.surface2,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          a.countryCode!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _SongResults extends ConsumerWidget {
  const _SongResults({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    if (query.trim().isEmpty) {
      return EmptyState(
        icon: Icons.music_note_rounded,
        title: s.t('typeToSearch'),
      );
    }
    final async = ref.watch(songResultsProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) =>
          ErrorState(onRetry: () => ref.invalidate(songResultsProvider)),
      data: (songs) {
        if (songs.isEmpty) {
          return EmptyState(
            icon: Icons.music_off_rounded,
            title: s.t('noSongs'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: songs.length,
          itemBuilder: (context, i) => SongTile(
            song: songs[i],
            onTap: () => openLyrics(context, ref, songs[i]),
          ),
        );
      },
    );
  }
}
