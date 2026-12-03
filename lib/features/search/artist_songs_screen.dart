import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/strings.dart';
import '../../data/countries.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';
import '../navigation.dart';

class ArtistRouteArgs {
  const ArtistRouteArgs(this.name, this.countryCode);
  final String name;
  final String? countryCode;
}

/// Songs of one artist, with a field to narrow down by song name.
class ArtistSongsScreen extends ConsumerStatefulWidget {
  const ArtistSongsScreen({super.key, required this.artist});
  final ArtistRouteArgs artist;

  @override
  ConsumerState<ArtistSongsScreen> createState() => _ArtistSongsScreenState();
}

class _ArtistSongsScreenState extends ConsumerState<ArtistSongsScreen> {
  final _debounce = Debouncer(const Duration(milliseconds: 400));
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    final country = countryByCode(widget.artist.countryCode);
    final args = (widget.artist.name, _query);
    final async = ref.watch(artistSongsProvider(args));

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  RoundIconButton(
                    icon: Directionality.of(context) == TextDirection.rtl
                        ? Icons.arrow_forward_rounded
                        : Icons.arrow_back_rounded,
                    label: s.t('back'),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 14),
                  ArtistAvatar(name: widget.artist.name, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScreenTitle(widget.artist.name, size: 28),
                        if (country != null)
                          Text(
                            country.name(s.code),
                            style: TextStyle(fontSize: 13, color: c.muted),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              PillField(
                hint: s.t('searchSongOf', {'a': widget.artist.name}),
                onChanged: (v) =>
                    _debounce.run(() => setState(() => _query = v)),
              ),
              const SizedBox(height: 20),
              SectionLabel(
                s.t('songsFound', {'n': '${async.value?.length ?? 0}'}),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: async.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => ErrorState(
                    onRetry: () => ref.invalidate(artistSongsProvider(args)),
                  ),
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
