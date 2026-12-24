import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/format.dart';

/// Global arama: tek alanda görev, not, etkinlik, proje, hedef ve hesap.
/// Veriler zaten bellekte olduğundan sonuçlar anında süzülür.
Future<void> showSearchSheet(BuildContext context, WidgetRef ref) {
  return showGlassSheet<void>(
    context: context,
    title: 'Ara',
    subtitle: 'Görev, not, etkinlik, proje, hedef, hesap…',
    builder: (_) => const _SearchBody(),
  );
}

class _SearchHit {
  const _SearchHit({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
}

class _SearchBody extends ConsumerStatefulWidget {
  const _SearchBody();

  @override
  ConsumerState<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends ConsumerState<_SearchBody> {
  final _ctrl = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<(String, List<_SearchHit>)> _groups() {
    final home = ref.watch(homeDataProvider).value;
    if (home == null || _q.trim().isEmpty) return const [];
    final q = _q.trim().toLowerCase();
    bool hit(String? s) => s != null && s.toLowerCase().contains(q);

    final groups = <(String, List<_SearchHit>)>[];

    final tasks = home.tasks
        .where((t) => hit(t.title) || hit(t.projectName))
        .map(
          (t) => _SearchHit(
            title: t.title,
            subtitle:
                '${t.done ? 'Tamamlandı' : 'Açık'}${t.dueAt == null ? '' : ' · ${Fmt.relativeDay(t.dueAt!, home.now)}'}${t.projectName == null ? '' : ' · ${t.projectName}'}',
            icon: t.done
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            route: '/plan',
          ),
        )
        .toList();
    if (tasks.isNotEmpty) groups.add(('Görevler', tasks));

    final notes = home.notes
        .where((n) => hit(n.title) || hit(n.folder))
        .map(
          (n) => _SearchHit(
            title: n.title,
            subtitle:
                '${n.folder.isEmpty ? 'Notlar' : n.folder} · ${Fmt.shortDate(n.updatedAt)}',
            icon: Icons.sticky_note_2_outlined,
            route: '/workspace',
          ),
        )
        .toList();
    if (notes.isNotEmpty) groups.add(('Notlar', notes));

    final events = home.events
        .where((e) => hit(e.title))
        .map(
          (e) => _SearchHit(
            title: e.title,
            subtitle: '${Fmt.shortDate(e.startAt)} · ${Fmt.time(e.startAt)}',
            icon: Icons.event_outlined,
            route: '/plan',
          ),
        )
        .toList();
    if (events.isNotEmpty) groups.add(('Etkinlikler', events));

    final projects = home.projects
        .where((p) => hit(p.name) || hit(p.description))
        .map(
          (p) => _SearchHit(
            title: p.name,
            subtitle: '${Fmt.percent(p.progress / 100)} tamamlandı',
            icon: Icons.folder_copy_outlined,
            route: '/projects',
          ),
        )
        .toList();
    if (projects.isNotEmpty) groups.add(('Projeler', projects));

    final goals = home.goals
        .where((g) => hit(g.title))
        .map(
          (g) => _SearchHit(
            title: g.title,
            subtitle: '${Fmt.percent(g.progress / 100)} · hedef',
            icon: Icons.flag_outlined,
            route: '/insights',
          ),
        )
        .toList();
    if (goals.isNotEmpty) groups.add(('Hedefler', goals));

    final accounts = home.finance.accounts
        .where((a) => hit(a.name))
        .map(
          (a) => _SearchHit(
            title: a.name,
            subtitle: Fmt.money(a.balanceMinor),
            icon: Icons.account_balance_wallet_outlined,
            route: '/finance',
          ),
        )
        .toList();
    if (accounts.isNotEmpty) groups.add(('Hesaplar', accounts));

    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final groups = _groups();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassField(
            controller: _ctrl,
            hint: 'Ara: görev, not, etkinlik, proje…',
            prefixIcon: Icons.search_rounded,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (v) => setState(() => _q = v),
          ),
          const SizedBox(height: 12),
          if (_q.trim().isEmpty)
            const EmptyHint(
              'Yazmaya başla; sonuçlar türlerine göre gruplanır.',
              icon: Icons.manage_search_rounded,
            )
          else if (groups.isEmpty)
            EmptyHint(
              '“${_q.trim()}” için sonuç bulunamadı.',
              icon: Icons.search_off_rounded,
            )
          else
            for (final (title, hits) in groups) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: Text(
                  Fmt.upperTr(title),
                  style: AppText.caption(
                    p,
                  ).copyWith(letterSpacing: 0.6, fontWeight: FontWeight.w700),
                ),
              ),
              for (final h in hits) ...[
                if (hits.indexOf(h) >= 6) const SizedBox.shrink(),
                Pressable(
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go(h.route);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: p.accentSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(h.icon, size: 17, color: p.accent),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                h.title,
                                style: AppText.cardTitle(p),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                h.subtitle,
                                style: AppText.caption(p),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.north_west_rounded,
                          size: 15,
                          color: p.textDim,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
        ],
      ),
    );
  }
}
