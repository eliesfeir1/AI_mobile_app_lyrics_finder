import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/strings.dart';
import '../../data/countries.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';
import '../navigation.dart';

/// Past searches with text + date filters and a "clear all" button.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _query = '';
  HistoryRange _range = HistoryRange.last30;
  DateTimeRange? _custom;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    final all = ref.watch(historyProvider);
    final items = filterHistory(
      all,
      query: _query,
      range: _range,
      from: _custom?.start,
      to: _custom?.end,
      now: DateTime.now(),
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: ScreenTitle(s.t('history'))),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.danger,
                      side: BorderSide(color: c.danger, width: 1.5),
                      minimumSize: const Size(0, 44),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: all.isEmpty
                        ? null
                        : () => _confirmClear(context),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(s.t('clearAll')),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              PillField(
                hint: s.t('searchHistory'),
                height: 52,
                highlight: false,
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final e in [
                      (HistoryRange.today, s.t('today')),
                      (HistoryRange.last7, s.t('last7')),
                      (HistoryRange.last30, s.t('last30')),
                    ]) ...[
                      FilterPill(
                        label: e.$2,
                        selected: _range == e.$1,
                        onTap: () => setState(() => _range = e.$1),
                      ),
                      const SizedBox(width: 8),
                    ],
                    FilterPill(
                      label: _range == HistoryRange.custom && _custom != null
                          ? _rangeLabel(_custom!, s.code)
                          : s.t('custom'),
                      selected: _range == HistoryRange.custom,
                      onTap: () => _pickRange(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: items.isEmpty
                    ? EmptyState(
                        icon: Icons.history_rounded,
                        title: all.isEmpty
                            ? s.t('historyEmpty')
                            : s.t('noMatches'),
                        message: all.isEmpty
                            ? s.t('historyEmptyHint')
                            : s.t('noMatchesHint'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: items.length,
                        itemBuilder: (context, i) =>
                            _HistoryTile(entry: items[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _rangeLabel(DateTimeRange r, String lang) {
    final f = DateFormat.MMMd(lang);
    return '${f.format(r.start)} – ${f.format(r.end)}';
  }

  Future<void> _pickRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: _custom,
    );
    if (picked != null) {
      setState(() {
        _custom = picked;
        _range = HistoryRange.custom;
      });
    }
  }

  Future<void> _confirmClear(BuildContext context) async {
    final s = context.s;
    final c = context.colors;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('clearTitle')),
        content: Text(s.t('clearBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.t('clearAll')),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(historyProvider.notifier).clear();
  }
}

class _HistoryTile extends ConsumerWidget {
  const _HistoryTile({required this.entry});
  final HistoryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = context.s;
    final country =
        countryByCode(entry.countryCode)?.name(s.code) ??
        s.t('anyCountryShort');
    final when = DateFormat.MMMd(s.code).add_Hm().format(entry.time);
    final subtitle = entry.kind == HistoryKind.artist
        ? '$country · $when'
        : '${entry.artist} · $country · $when';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                if (entry.kind == HistoryKind.artist) {
                  openArtist(
                    context,
                    ref,
                    entry.artist,
                    countryCode: entry.countryCode,
                  );
                } else {
                  openLyrics(
                    context,
                    ref,
                    Song(
                      title: entry.title,
                      artist: entry.artist,
                      countryCode: entry.countryCode,
                    ),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 0, 12),
                child: Row(
                  children: [
                    Icon(
                      entry.kind == HistoryKind.artist
                          ? Icons.person_search_rounded
                          : Icons.music_note_rounded,
                      size: 22,
                      color: c.muted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: c.text,
                            ),
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: c.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            tooltip: s.t('delete'),
            onPressed: () =>
                ref.read(historyProvider.notifier).remove(entry.id),
            icon: Icon(Icons.close_rounded, size: 20, color: c.muted),
          ),
        ],
      ),
    );
  }
}
