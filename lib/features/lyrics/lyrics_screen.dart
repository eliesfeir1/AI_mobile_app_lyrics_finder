import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/strings.dart';
import '../../data/chordpro.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

/// Lyrics for one song, with an optional chords layer above the lines.
class LyricsScreen extends ConsumerStatefulWidget {
  const LyricsScreen({super.key, required this.song});
  final Song song;

  @override
  ConsumerState<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends ConsumerState<LyricsScreen> {
  late bool _chordsOn;
  int _shift = 0;
  double _fontSize = 20;

  @override
  void initState() {
    super.initState();
    _chordsOn = ref.read(settingsProvider).chordsDefault;
  }

  static bool _isArabic(String text) => RegExp(r'[؀-ۿ]').hasMatch(text);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    final song = widget.song;
    final userChords = ref.watch(userChordsProvider);
    final chordsText = LyricsRepository.chordsFor(song, userChords);
    final lyricsAsync = ref.watch(lyricsProvider(song));
    final hasChords = chordsText != null;
    final chordLines = hasChords
        ? ChordPro.parse(chordsText)
        : const <ChordLine>[];
    final firstChord = chordLines
        .expand((l) => l.segments)
        .map((e) => e.chord)
        .firstWhere((e) => e.isNotEmpty, orElse: () => '');

    final lyricsText =
        lyricsAsync.value?.text ??
        (hasChords ? ChordPro.toPlain(chordsText) : null);
    final rtl =
        _isArabic(song.title) ||
        (lyricsText != null &&
            _isArabic(lyricsText.substring(0, lyricsText.length.clamp(0, 80))));

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  RoundIconButton(
                    icon: Directionality.of(context) == TextDirection.rtl
                        ? Icons.arrow_forward_rounded
                        : Icons.arrow_back_rounded,
                    label: s.t('back'),
                    onPressed: () => context.pop(),
                  ),
                  const Spacer(),
                  RoundIconButton(
                    icon: Icons.copy_rounded,
                    label: s.t('copy'),
                    onPressed: lyricsText == null
                        ? null
                        : () async {
                            await Clipboard.setData(
                              ClipboardData(text: lyricsText),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(s.t('copied'))),
                            );
                          },
                  ),
                  const SizedBox(width: 8),
                  RoundIconButton(
                    icon: Icons.ios_share_rounded,
                    label: s.t('share'),
                    onPressed: lyricsText == null
                        ? null
                        : () => SharePlus.instance.share(
                            ShareParams(
                              text:
                                  '${song.title} — ${song.artist}\n\n$lyricsText',
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: c.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.border),
                    ),
                    child: FavoriteButton(song: song),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScreenTitle(song.title, size: 32),
                  const SizedBox(height: 4),
                  Text(
                    [song.artist, if (song.worship) s.t('worship')].join(' · '),
                    style: TextStyle(fontSize: 14, color: c.muted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: _Controls(
                chordsOn: _chordsOn,
                chordsAvailable: hasChords,
                keyLabel: firstChord.isEmpty
                    ? null
                    : ChordPro.transposeChord(firstChord, _shift),
                onChords: (v) => setState(() => _chordsOn = v),
                onTranspose: (d) => setState(() => _shift += d),
                onFont: (d) => setState(
                  () => _fontSize = (_fontSize + d).clamp(15, 34).toDouble(),
                ),
              ),
            ),
            Expanded(
              child: _body(
                context,
                lyricsAsync: lyricsAsync,
                chordLines: chordLines,
                hasChords: hasChords,
                rtl: rtl,
                lyricsText: lyricsText,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
              child: Text(
                _sourceLine(context, lyricsAsync.value, hasChords, userChords),
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _sourceLine(
    BuildContext context,
    LyricsResult? lyrics,
    bool hasChords,
    Map<String, String> userChords,
  ) {
    final s = context.s;
    final parts = <String>[];
    if (lyrics != null) {
      parts.add(
        s.t('lyricsFrom', {
          's': lyrics.source == 'bundled'
              ? s.t('bundledLibrary')
              : lyrics.source,
        }),
      );
    }
    if (hasChords) {
      parts.add(
        s.t('chordsFrom', {
          's': userChords.containsKey(widget.song.key)
              ? s.t('yourChords')
              : s.t('bundledLibrary'),
        }),
      );
    }
    return parts.join(' · ');
  }

  Widget _body(
    BuildContext context, {
    required AsyncValue<LyricsResult> lyricsAsync,
    required List<ChordLine> chordLines,
    required bool hasChords,
    required bool rtl,
    required String? lyricsText,
  }) {
    final s = context.s;
    final c = context.colors;
    final showChordView = _chordsOn && hasChords;

    Widget content;
    if (showChordView) {
      content = _ChordBlock(
        lines: chordLines,
        shift: _shift,
        fontSize: _fontSize,
        rtl: rtl,
      );
    } else if (lyricsText != null) {
      content = Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: SizedBox(
          width: double.infinity,
          child: Text(
            lyricsText,
            style: TextStyle(
              fontSize: _fontSize,
              height: rtl ? 1.8 : 1.5,
              fontWeight: FontWeight.w500,
              color: c.text,
            ),
          ),
        ),
      );
    } else {
      content = lyricsAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.only(top: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => e is LyricsNotFound
            ? Padding(
                padding: const EdgeInsets.only(top: 24),
                child: EmptyState(
                  icon: Icons.lyrics_outlined,
                  title: s.t('noLyrics'),
                  message: s.t('noLyricsHint'),
                  action: _chordsButton(context, hasChords),
                ),
              )
            : Padding(
                padding: const EdgeInsets.only(top: 24),
                child: ErrorState(
                  onRetry: () => ref.invalidate(lyricsProvider(widget.song)),
                ),
              ),
        data: (_) => const SizedBox.shrink(),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      children: [
        if (_chordsOn && !hasChords && lyricsText != null)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: c.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.t('noChords'),
                    style: TextStyle(fontSize: 14, color: c.muted),
                  ),
                ),
                TextButton(
                  onPressed: () => _editChords(context, null, lyricsText),
                  child: Text(
                    s.t('addChords'),
                    style: TextStyle(
                      color: c.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        content,
        if (hasChords &&
            ref.read(userChordsProvider).containsKey(widget.song.key))
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _editChords(
                context,
                ref.read(userChordsProvider)[widget.song.key],
                lyricsText ?? '',
              ),
              icon: Icon(Icons.edit_outlined, size: 18, color: c.accent),
              label: Text(s.t('editChords'), style: TextStyle(color: c.accent)),
            ),
          ),
      ],
    );
  }

  Widget? _chordsButton(BuildContext context, bool hasChords) {
    if (hasChords) return null;
    final c = context.colors;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.accent,
        side: BorderSide(color: c.accent),
        minimumSize: const Size(0, 48),
        shape: const StadiumBorder(),
      ),
      onPressed: () => _editChords(context, null, ''),
      child: Text(context.s.t('addChords')),
    );
  }

  Future<void> _editChords(
    BuildContext context,
    String? existing,
    String seedLyrics,
  ) async {
    final s = context.s;
    final c = context.colors;
    final controller = TextEditingController(text: existing ?? seedLyrics);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? s.t('addChords') : s.t('editChords')),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('chordsHelp'),
                style: TextStyle(fontSize: 13, color: c.muted, height: 1.4),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 10,
                minLines: 6,
                style: TextStyle(fontSize: 14, color: c.text),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: c.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: c.border),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (existing != null)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(''),
              child: Text(s.t('delete'), style: TextStyle(color: c.danger)),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.accent,
              foregroundColor: c.onAccent,
            ),
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) {
      ref.read(userChordsProvider.notifier).set(widget.song, result);
      if (result.trim().isNotEmpty) setState(() => _chordsOn = true);
    }
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.chordsOn,
    required this.chordsAvailable,
    required this.keyLabel,
    required this.onChords,
    required this.onTranspose,
    required this.onFont,
  });

  final bool chordsOn;
  final bool chordsAvailable;
  final String? keyLabel;
  final ValueChanged<bool> onChords;
  final ValueChanged<int> onTranspose;
  final ValueChanged<double> onFont;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.s;
    final showTranspose = chordsOn && chordsAvailable && keyLabel != null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: c.border),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Switch(
                value: chordsOn,
                onChanged: onChords,
                activeThumbColor: c.onAccent,
                activeTrackColor: c.accent,
              ),
              Text(
                s.t('chords'),
                style: TextStyle(fontWeight: FontWeight.w600, color: c.text),
              ),
            ],
          ),
          if (showTranspose)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: s.t('transposeDown'),
                  onPressed: () => onTranspose(-1),
                  icon: Icon(Icons.remove_rounded, color: c.text),
                ),
                Text(
                  s.t('key', {'k': keyLabel!}),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: c.chord,
                  ),
                ),
                IconButton(
                  tooltip: s.t('transposeUp'),
                  onPressed: () => onTranspose(1),
                  icon: Icon(Icons.add_rounded, color: c.text),
                ),
              ],
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: s.t('smaller'),
                onPressed: () => onFont(-2),
                icon: Text(
                  'A',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.text,
                  ),
                ),
              ),
              IconButton(
                tooltip: s.t('larger'),
                onPressed: () => onFont(2),
                icon: Text(
                  'A',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: c.text,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChordBlock extends StatelessWidget {
  const _ChordBlock({
    required this.lines,
    required this.shift,
    required this.fontSize,
    required this.rtl,
  });

  final List<ChordLine> lines;
  final int shift;
  final double fontSize;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lyricStyle = TextStyle(
      fontSize: fontSize,
      height: rtl ? 1.7 : 1.35,
      fontWeight: FontWeight.w500,
      color: c.text,
    );
    final chordStyle = TextStyle(
      fontSize: (fontSize * 0.7).clamp(13, 22).toDouble(),
      fontWeight: FontWeight.w700,
      color: c.chord,
      fontFamily: AppFonts.enabled ? null : null,
    );
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            if (line.isBlank)
              const SizedBox(height: 18)
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    for (final seg in line.segments)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              seg.chord.isEmpty
                                  ? ' '
                                  : '${ChordPro.transposeChord(seg.chord, shift)} ',
                              style: chordStyle,
                            ),
                          ),
                          Text(seg.text, softWrap: false, style: lyricStyle),
                        ],
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
