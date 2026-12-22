import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/repo.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

enum QuickKind { task, event, note, transaction, habit }

Future<void> showQuickAdd(BuildContext context, WidgetRef ref) async {
  final kind = await showGlassSheet<QuickKind>(
    context: context,
    title: 'Hızlı ekle',
    subtitle: 'Birkaç saniyede kaydet; ilgili modüle otomatik işlenir.',
    builder: (ctx) => _QuickMenu(),
  );
  if (kind == null || !context.mounted) return;
  switch (kind) {
    case QuickKind.task:
      await _showTaskForm(context, ref);
    case QuickKind.event:
      await _showEventForm(context, ref);
    case QuickKind.note:
      await _showNoteForm(context, ref);
    case QuickKind.transaction:
      await _showTransactionForm(context, ref);
    case QuickKind.habit:
      await _showHabitForm(context, ref);
  }
}

class _QuickMenu extends StatelessWidget {
  const _QuickMenu();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final items = <(QuickKind, String, String, IconData)>[
      (QuickKind.task, 'Görev', 'Yapılacak iş', Icons.check_circle_outline_rounded),
      (QuickKind.event, 'Etkinlik', 'Takvime ekle', Icons.event_available_rounded),
      (QuickKind.note, 'Not', 'Fikir, günlük, araştırma', Icons.edit_note_rounded),
      (QuickKind.transaction, 'Harcama / Gelir', 'Finansa işle', Icons.payments_outlined),
      (QuickKind.habit, 'Alışkanlık', 'Günlük rutin', Icons.autorenew_rounded),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        children: [
          for (final (kind, title, sub, icon) in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                radius: 20,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                onTap: () => Navigator.of(context).pop(kind),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: p.accentSoft, shape: BoxShape.circle),
                      child: Icon(icon, color: p.accent, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: AppText.cardTitle(p)),
                          const SizedBox(height: 2),
                          Text(sub, style: AppText.caption(p)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: p.textDim),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Ortak form parçaları ──────────────────────────────────

Future<void> _commit(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function(Repo repo) action,
  String toast,
) async {
  final repo = await ref.read(repoProvider.future);
  await action(repo);
  ref.refreshAll();
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  Navigator.of(context).pop();
  messenger.showSnackBar(SnackBar(content: Text(toast), duration: const Duration(seconds: 2)));
}

class _FormWrap extends StatelessWidget {
  const _FormWrap({required this.children, required this.submitLabel, required this.onSubmit});

  final List<Widget> children;
  final String submitLabel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...children,
          const SizedBox(height: 18),
          Pressable(
            onTap: onSubmit,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(color: p.accent.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8)),
                ],
              ),
              child: Text(
                submitLabel,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.options, required this.selected, required this.onSelect});

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          Pressable(
            onTap: () => onSelect(o),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: selected == o ? p.accent : p.accentSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                o,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected == o ? p.onAccent : p.accent,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Görev formu ──────────────────────────────────────────

Future<void> _showTaskForm(BuildContext context, WidgetRef ref) {
  return showGlassSheet<void>(
    context: context,
    title: 'Yeni görev',
    subtitle: 'Öncelik ve son tarih ana ekrandaki özeti besler.',
    builder: (_) => const _TaskForm(),
  );
}

class _TaskForm extends ConsumerStatefulWidget {
  const _TaskForm();

  @override
  ConsumerState<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<_TaskForm> {
  final _title = TextEditingController();
  String _priority = 'Orta';
  String _due = 'Bugün';

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _FormWrap(
      submitLabel: 'Görevi ekle',
      onSubmit: () async {
        final title = _title.text.trim();
        if (title.isEmpty) return;
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final dueAt = switch (_due) {
          'Bugün' => today.add(const Duration(hours: 18)),
          'Yarın' => today.add(const Duration(days: 1, hours: 18)),
          'Bu hafta' => today.add(const Duration(days: 3, hours: 18)),
          _ => null,
        };
        final priority = switch (_priority) { 'Yüksek' => 2, 'Düşük' => 0, _ => 1 };
        await _commit(
          context,
          ref,
          (repo) => repo.addTask(title: title, priority: priority, dueAt: dueAt),
          'Görev eklendi',
        );
      },
      children: [
        GlassField(controller: _title, hint: 'Örn. Sunum taslağını bitir', autofocus: true),
        const SizedBox(height: 16),
        Text('Öncelik', style: AppText.label(context.pal)),
        const SizedBox(height: 8),
        _ChoiceRow(options: const ['Düşük', 'Orta', 'Yüksek'], selected: _priority, onSelect: (v) => setState(() => _priority = v)),
        const SizedBox(height: 16),
        Text('Son tarih', style: AppText.label(context.pal)),
        const SizedBox(height: 8),
        _ChoiceRow(options: const ['Bugün', 'Yarın', 'Bu hafta', 'Tarih yok'], selected: _due, onSelect: (v) => setState(() => _due = v)),
      ],
    );
  }
}

// ── Etkinlik formu ───────────────────────────────────────

Future<void> _showEventForm(BuildContext context, WidgetRef ref) {
  return showGlassSheet<void>(
    context: context,
    title: 'Yeni etkinlik',
    subtitle: 'Takvime ve günün programına eklenir.',
    builder: (_) => const _EventForm(),
  );
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm();

  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<_EventForm> {
  final _title = TextEditingController();
  late TimeOfDay _start;
  int _durationMin = 60;
  String _kind = 'Diğer';

  @override
  void initState() {
    super.initState();
    final next = DateTime.now().add(const Duration(hours: 1));
    _start = TimeOfDay(hour: next.hour, minute: 0);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return _FormWrap(
      submitLabel: 'Takvime ekle',
      onSubmit: () async {
        final title = _title.text.trim();
        if (title.isEmpty) return;
        final next = DateTime.now().add(const Duration(hours: 1));
        final start = DateTime(next.year, next.month, next.day, _start.hour, _start.minute);
        final kindKey = switch (_kind) {
          'İş' => 'work',
          'Kişi' => 'person',
          'Sağlık' => 'health',
          'Finans' => 'finance',
          'Proje' => 'project',
          _ => 'other',
        };
        await _commit(
          context,
          ref,
          (repo) => repo.addEvent(title: title, startAt: start, endAt: start.add(Duration(minutes: _durationMin)), kind: kindKey),
          'Etkinlik takvime eklendi',
        );
      },
      children: [
        GlassField(controller: _title, hint: 'Örn. Ekiple haftalık toplantı', autofocus: true),
        const SizedBox(height: 16),
        Row(
          children: [
            Text('Başlangıç', style: AppText.label(p)),
            const SizedBox(width: 12),
            Pressable(
              onTap: () async {
                final picked = await showTimePicker(context: context, initialTime: _start);
                if (picked != null) setState(() => _start = picked);
              },
              child: Pill(
                '${_start.hour.toString().padLeft(2, '0')}:${_start.minute.toString().padLeft(2, '0')}',
                bg: p.accentSoft,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Süre', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: const ['30 dk', '60 dk', '90 dk'],
          selected: '$_durationMin dk',
          onSelect: (v) => setState(() => _durationMin = int.parse(v.split(' ').first)),
        ),
        const SizedBox(height: 16),
        Text('Tür', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: const ['İş', 'Kişi', 'Sağlık', 'Finans', 'Proje', 'Diğer'],
          selected: _kind,
          onSelect: (v) => setState(() => _kind = v),
        ),
      ],
    );
  }
}

// ── Not formu ────────────────────────────────────────────

Future<void> _showNoteForm(BuildContext context, WidgetRef ref) {
  return showGlassSheet<void>(
    context: context,
    title: 'Yeni not',
    subtitle: 'Hızlı not, fikir veya günlük kaydı.',
    builder: (_) => const _NoteForm(),
  );
}

class _NoteForm extends ConsumerStatefulWidget {
  const _NoteForm();

  @override
  ConsumerState<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends ConsumerState<_NoteForm> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  String _folder = 'Fikirler';

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _FormWrap(
      submitLabel: 'Notu kaydet',
      onSubmit: () async {
        final title = _title.text.trim();
        if (title.isEmpty) return;
        final kind = switch (_folder) {
          'Günlük' => 'journal',
          'İş' => 'meeting',
          'Araştırma' => 'research',
          _ => 'quick',
        };
        await _commit(
          context,
          ref,
          (repo) => repo.addNote(title: title, body: _body.text.trim(), folder: _folder, kind: kind),
          'Not kaydedildi',
        );
      },
      children: [
        GlassField(controller: _title, hint: 'Not başlığı', autofocus: true),
        const SizedBox(height: 12),
        GlassField(controller: _body, hint: 'Birkaç satır yeterli…', maxLines: 5),
        const SizedBox(height: 16),
        Text('Klasör', style: AppText.label(context.pal)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: const ['Fikirler', 'Günlük', 'İş', 'Araştırma', 'Finans'],
          selected: _folder,
          onSelect: (v) => setState(() => _folder = v),
        ),
      ],
    );
  }
}

// ── İşlem formu ──────────────────────────────────────────

Future<void> _showTransactionForm(BuildContext context, WidgetRef ref) {
  return showGlassSheet<void>(
    context: context,
    title: 'Harcama / Gelir',
    subtitle: 'Finans özeti ve net servet anında güncellenir.',
    builder: (_) => const _TransactionForm(),
  );
}

class _TransactionForm extends ConsumerStatefulWidget {
  const _TransactionForm();

  @override
  ConsumerState<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<_TransactionForm> {
  final _amount = TextEditingController();
  bool _expense = true;
  String _category = 'Market';

  static const _expenseCats = ['Market', 'Ulaşım', 'Yemek', 'Fatura', 'Eğlence', 'Sağlık'];
  static const _incomeCats = ['Maaş', 'Ek gelir', 'Faiz', 'Diğer'];

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final cats = _expense ? _expenseCats : _incomeCats;
    return _FormWrap(
      submitLabel: _expense ? 'Gideri kaydet' : 'Geliri kaydet',
      onSubmit: () async {
        // "1.250" binlik ayırıcı, "12,5" / "12.5" ondalık; ikisini de kabul et.
        final input = _amount.text.trim().replaceAll(' ', '').replaceAll('₺', '');
        final String raw;
        if (input.contains(',')) {
          raw = input.replaceAll('.', '').replaceAll(',', '.');
        } else {
          final parts = input.split('.');
          raw = (parts.length == 2 && parts[1].length != 3) ? input : input.replaceAll('.', '');
        }
        final value = double.tryParse(raw);
        if (value == null || value <= 0) return;
        await _commit(
          context,
          ref,
          (repo) => repo.addTransaction(kind: _expense ? 'expense' : 'income', category: _category, amountMinor: (value * 100).round()),
          _expense ? 'Gider kaydedildi' : 'Gelir kaydedildi',
        );
      },
      children: [
        Row(
          children: [
            Expanded(
              child: _SegBtn(label: 'Gider', selected: _expense, onTap: () => setState(() { _expense = true; _category = _expenseCats.first; })),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SegBtn(label: 'Gelir', selected: !_expense, onTap: () => setState(() { _expense = false; _category = _incomeCats.first; })),
            ),
          ],
        ),
        const SizedBox(height: 14),
        GlassField(
          controller: _amount,
          hint: 'Tutar (₺)',
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          prefixIcon: Icons.currency_lira_rounded,
        ),
        const SizedBox(height: 16),
        Text('Kategori', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(options: cats, selected: _category, onSelect: (v) => setState(() => _category = v)),
      ],
    );
  }
}

class _SegBtn extends StatelessWidget {
  const _SegBtn({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.accent : p.accentSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: selected ? p.onAccent : p.accent,
          ),
        ),
      ),
    );
  }
}

// ── Alışkanlık formu ─────────────────────────────────────

Future<void> _showHabitForm(BuildContext context, WidgetRef ref) {
  return showGlassSheet<void>(
    context: context,
    title: 'Yeni alışkanlık',
    subtitle: 'Her gün tek dokunuşla işaretle.',
    builder: (_) => const _HabitForm(),
  );
}

class _HabitForm extends ConsumerStatefulWidget {
  const _HabitForm();

  @override
  ConsumerState<_HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends ConsumerState<_HabitForm> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _FormWrap(
      submitLabel: 'Alışkanlığı ekle',
      onSubmit: () async {
        final name = _name.text.trim();
        if (name.isEmpty) return;
        await _commit(context, ref, (repo) => repo.addHabit(name), 'Alışkanlık eklendi');
      },
      children: [
        GlassField(controller: _name, hint: 'Örn. 20 sayfa kitap oku', autofocus: true),
        const SizedBox(height: 10),
        Text(
          'Alışkanlık bugünden itibaren takip edilir; ana ekranda tek dokunuşla işaretlenir.',
          style: AppText.caption(context.pal),
        ),
      ],
    );
  }
}
