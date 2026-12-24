import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/format.dart';
import '../../domain/insights.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final async = ref.watch(homeDataProvider);
    final home = async.value;
    if (home == null) {
      return Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: p.accent),
        ),
      );
    }
    final now = home.now;
    final engine = InsightsEngine(home);
    final o = engine.overview();
    final briefing = engine.briefing();

    final monthDone = home.tasks
        .where(
          (t) =>
              t.done &&
              t.doneAt != null &&
              t.doneAt!.year == now.year &&
              t.doneAt!.month == now.month,
        )
        .length;
    final openTasks = home.tasks.where((t) => !t.done).length;
    final habitAvg = home.habits.isEmpty
        ? 0.0
        : home.habits.fold<int>(
                0,
                (s, h) => s + h.last7.where((d) => d).length,
              ) /
              (home.habits.length * 7);
    final doneHabitsToday = home.habits.where((h) => h.doneToday).length;
    final goals = home.goals;
    final goalAvg = engine.goalsAverage();
    final bestGoal = goals.isEmpty
        ? null
        : (List<GoalItem>.of(
            goals,
          )..sort((a, b) => b.progress.compareTo(a.progress))).first;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          118 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Analiz', style: AppText.pageTitle(p))),
                Pill(Fmt.monthYear(now)),
              ],
            ),
            const SizedBox(height: 16),

            // ── Günlük / Haftalık / Aylık ilerleme ────────
            GlassCard(
              child: Row(
                children: [
                  Expanded(
                    child: _ProgressCol(label: 'Günlük', value: o.progress),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _ProgressCol(label: 'Haftalık', value: o.weekly),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _ProgressCol(label: 'Aylık', value: o.monthly),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Brifing ───────────────────────────────────
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionRow('Günlük brifing', trailing: Pill(o.statusLabel)),
                  const SizedBox(height: 10),
                  for (final line in briefing.lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: p.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              line,
                              style: AppText.body(p)
                                  .copyWith(fontSize: 14.5, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    'Brifing kurallı analizle, senin verinden üretilir; dışarıya veri gönderilmez.',
                    style: AppText.caption(p).copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Bu ayın özeti ─────────────────────────────
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'Tamamlanan görev',
                    value: '$monthDone',
                    sub: 'bu ay',
                    color: p.success,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    label: 'Net birikim',
                    value: Fmt.money(home.finance.savingsMinor),
                    sub: 'gelir − gider',
                    color: p.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'Hedef ortalaması',
                    value: Fmt.percent(goalAvg),
                    sub: '${goals.length} hedef',
                    color: p.text,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    label: 'Alışkanlık devamlılığı',
                    value: Fmt.percent(habitAvg),
                    sub: 'son 7 gün',
                    color: p.text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Aylık değerlendirme ───────────────────────
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionRow('${Fmt.month(now)} değerlendirmesi'),
                  const SizedBox(height: 10),
                  _ReviewRow(
                    icon: Icons.savings_outlined,
                    title: 'Finans',
                    text:
                        'Bu ay ${Fmt.money(home.finance.incomeMinor)} gelir, ${Fmt.money(home.finance.expenseMinor)} gider; '
                        '${home.finance.savingsMinor >= 0 ? '${Fmt.money(home.finance.savingsMinor)} biriktirdin' : '${Fmt.money(-home.finance.savingsMinor)} açık verdin'}.',
                  ),
                  _ReviewRow(
                    icon: Icons.task_alt_rounded,
                    title: 'Üretkenlik',
                    text:
                        'Bu ay $monthDone görev tamamladın; şu an $openTasks açık görevin var.',
                  ),
                  _ReviewRow(
                    icon: Icons.favorite_outline_rounded,
                    title: 'Sağlık & alışkanlıklar',
                    text:
                        'Bugün $doneHabitsToday/${home.habits.length} alışkanlık tamamlandı; son 7 günde ortalama devamlılık ${Fmt.percent(habitAvg)}.',
                  ),
                  _ReviewRow(
                    icon: Icons.flag_outlined,
                    title: 'Hedefler',
                    text: bestGoal == null
                        ? 'Henüz hedef tanımlanmadı.'
                        : 'Ortalama ilerleme ${Fmt.percent(goalAvg)}; en yakın hedefin “${bestGoal.title}” (${Fmt.percent(bestGoal.progress / 100)}).',
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Hedefler ──────────────────────────────────
            if (goals.isNotEmpty) ...[
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionRow(
                      'Hedefler',
                      trailing: Text(
                        '${goals.length} hedef',
                        style: AppText.caption(p),
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < goals.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      _GoalLine(goal: goals[i], now: now),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── Alışkanlık performansı ────────────────────
            if (home.habits.isNotEmpty)
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionRow(
                      'Alışkanlık performansı',
                      trailing: Text('son 7 gün', style: AppText.caption(p)),
                    ),
                    const SizedBox(height: 10),
                    for (final h in home.habits)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(h.name, style: AppText.body(p)),
                            ),
                            if (h.streak > 0) ...[
                              Text(
                                '${h.streak} gün seri',
                                style: AppText.caption(p),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Text(
                              '${h.last7.where((d) => d).length}/7',
                              style: AppText.value(
                                p,
                                size: 15,
                                color: p.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProgressCol extends StatelessWidget {
  const _ProgressCol({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppText.caption(p),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(Fmt.percent(value), style: AppText.value(p, size: 15)),
          ],
        ),
        const SizedBox(height: 8),
        ProgressLine(value: value),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
  });

  final String label;
  final String value;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return GlassCard(
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppText.caption(p),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppText.value(p, size: 25, color: color)),
          ),
          const SizedBox(height: 4),
          Text(sub, style: AppText.caption(p)),
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.icon,
    required this.title,
    required this.text,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: p.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.cardTitle(p)),
                const SizedBox(height: 2),
                Text(text, style: AppText.label(p).copyWith(height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalLine extends StatelessWidget {
  const _GoalLine({required this.goal, required this.now});

  final GoalItem goal;
  final DateTime now;

  String get _horizon => switch (goal.horizon) {
    'daily' => 'Günlük',
    'weekly' => 'Haftalık',
    'monthly' => 'Aylık',
    'yearly' => 'Yıllık',
    'three_year' => '3 yıllık',
    'five_year' => '5 yıllık',
    _ => 'Hedef',
  };

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                goal.title,
                style: AppText.cardTitle(p),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              Fmt.percent(goal.progress / 100),
              style: AppText.value(p, size: 16),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ProgressLine(value: goal.progress / 100, height: 6),
        const SizedBox(height: 6),
        Row(
          children: [
            Pill(
              _horizon,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              fontSize: 11,
            ),
            const Spacer(),
            if (goal.targetDate != null)
              Text(
                Fmt.daysFromNow(goal.targetDate!, now),
                style: AppText.caption(p),
              ),
          ],
        ),
      ],
    );
  }
}
