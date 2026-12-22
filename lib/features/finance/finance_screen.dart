import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/format.dart';
import '../shared/quick_add.dart';

class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final async = ref.watch(homeDataProvider);
    final home = async.value;
    if (home == null) {
      return Center(
        child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4, color: p.accent)),
      );
    }
    final f = home.finance;
    final base = f.netWorthMinor - f.savingsMinor;
    final pct = base > 0 ? (f.savingsMinor / base) * 100 : 0.0;

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 150 + MediaQuery.of(context).padding.bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Finans', style: AppText.pageTitle(p))),
                    Pill(Fmt.month(home.now)),
                  ],
                ),
                const SizedBox(height: 16),

                // ── Net servet + 6 aylık grafik ──────────────
                GlassCard(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Net servet', style: AppText.label(p)),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(Fmt.money(f.netWorthMinor), style: AppText.value(p, size: 36)),
                      ),
                      const SizedBox(height: 10),
                      Pill(
                        '${pct >= 0 ? '+' : '−'}%${trDecimal(pct.abs())} bu ay',
                        bg: (pct >= 0 ? p.accent : p.danger).withValues(alpha: 0.12),
                        fg: pct >= 0 ? p.accent : p.danger,
                      ),
                      const SizedBox(height: 18),
                      _MonthlyBars(months: f.monthly),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _LegendDot(color: p.accent, label: 'Gelir'),
                          const SizedBox(width: 16),
                          _LegendDot(color: p.chart, label: 'Gider'),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Bu ay ${Fmt.money(f.incomeMinor)} gelir · ${Fmt.money(f.expenseMinor)} gider',
                        style: AppText.caption(p),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── Hesaplar ────────────────────────────────
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionRow('Hesaplar', trailing: Text('${f.accounts.length} hesap', style: AppText.caption(p))),
                      const SizedBox(height: 8),
                      if (f.accounts.isEmpty)
                        const EmptyHint('Henüz hesap yok.')
                      else
                        for (final a in f.accounts)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Row(
                              children: [
                                Expanded(child: Text(a.name, style: AppText.body(p))),
                                Text(Fmt.money(a.balanceMinor), style: AppText.value(p, size: 16)),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── Yaklaşan ödemeler ────────────────────────
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionRow(
                        'Yaklaşan ödemeler',
                        trailing: Text('${Fmt.money(f.debtMinor)} borç', style: AppText.caption(p)),
                      ),
                      const SizedBox(height: 8),
                      if (f.upcomingPayments.isEmpty)
                        const EmptyHint('Yaklaşan ödeme yok.')
                      else
                        for (final pay in f.upcomingPayments)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 48,
                                  child: Text(Fmt.shortDate(pay.dueAt), style: AppText.time(p)),
                                ),
                                const SizedBox(width: 6),
                                Expanded(child: Text(pay.title, style: AppText.cardTitle(p))),
                                Pill(Fmt.money(pay.amountMinor)),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── Birikim hedefleri ─────────────────────────
                for (final g in f.savingsGoals) ...[
                  _SavingsCard(goal: g),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
        Positioned(
          right: 20,
          bottom: 96 + MediaQuery.of(context).padding.bottom,
          child: Semantics(
            label: 'Hızlı ekle',
            button: true,
            child: Pressable(
              onTap: () => showQuickAdd(context, ref),
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: p.accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: p.accent.withValues(alpha: 0.38),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ExcludeSemantics(child: Icon(Icons.add_rounded, color: p.onAccent, size: 30)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthlyBars extends StatelessWidget {
  const _MonthlyBars({required this.months});

  final List<MonthBar> months;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    var maxVal = 1;
    for (final m in months) {
      maxVal = math.max(maxVal, math.max(m.incomeMinor, m.expenseMinor));
    }
    const chartHeight = 92.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final m in months)
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: chartHeight,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _Bar(height: chartHeight * (m.incomeMinor / maxVal).clamp(0.05, 1), color: p.accent),
                      const SizedBox(width: 4),
                      _Bar(height: chartHeight * (m.expenseMinor / maxVal).clamp(0.05, 1), color: p.chart),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(Fmt.monthShort(m.month), style: AppText.caption(p).copyWith(fontSize: 10.5)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: height),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, h, _) => Container(
        width: 7,
        height: h,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4), bottom: Radius.circular(2)),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2.5)),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppText.caption(p)),
      ],
    );
  }
}

class _SavingsCard extends StatelessWidget {
  const _SavingsCard({required this.goal});

  final SavingsGoalItem goal;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(goal.name, style: AppText.section(p))),
              Text(
                '${Fmt.money(goal.currentMinor)} / ${Fmt.money(goal.targetMinor)}',
                style: AppText.label(p),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ProgressLine(value: goal.ratio),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('%${(goal.ratio * 100).round()} tamamlandı', style: AppText.caption(p)),
              const Spacer(),
              if (goal.dueAt != null) Text('Hedef ${Fmt.shortDate(goal.dueAt!)}', style: AppText.caption(p)),
            ],
          ),
        ],
      ),
    );
  }
}
