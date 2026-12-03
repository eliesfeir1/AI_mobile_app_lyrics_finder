import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/providers.dart';
import 'search/artist_songs_screen.dart';

/// Opens the lyrics for [song] and records it in the history.
void openLyrics(BuildContext context, WidgetRef ref, Song song) {
  ref
      .read(historyProvider.notifier)
      .add(
        kind: HistoryKind.song,
        title: song.title,
        artist: song.artist,
        countryCode:
            song.countryCode ?? ref.read(searchFiltersProvider).countryCode,
      );
  context.push('/lyrics', extra: song);
}

/// Opens the song list of one artist and records the search in the history.
void openArtist(
  BuildContext context,
  WidgetRef ref,
  String name, {
  String? countryCode,
  bool record = true,
}) {
  if (record) {
    ref
        .read(historyProvider.notifier)
        .add(
          kind: HistoryKind.artist,
          title: name,
          artist: name,
          countryCode: countryCode,
        );
  }
  context.push('/artist', extra: ArtistRouteArgs(name, countryCode));
}
