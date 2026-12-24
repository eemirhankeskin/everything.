import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/format.dart';
import 'actions.dart';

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
      await showTaskForm(context);
    case QuickKind.event:
      await showEventForm(context);
    case QuickKind.note:
      await showNoteForm(context);
    case QuickKind.transaction:
      await showTransactionForm(context);
    case QuickKind.habit:
      await showHabitForm(context);
  }
}

class _QuickMenu extends StatelessWidget {
  const _QuickMenu();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final items = <(QuickKind, String, String, IconData)>[
      (
        QuickKind.task,
        'Görev',
        'Yapılacak iş',
        Icons.check_circle_outline_rounded,
      ),
      (
        QuickKind.event,
        'Etkinlik',
        'Takvime ekle',
        Icons.event_available_rounded,
      ),
      (
        QuickKind.note,
        'Not',
        'Fikir, günlük, araştırma',
        Icons.edit_note_rounded,
      ),
      (
        QuickKind.transaction,
        'Harcama / Gelir',
        'Finansa işle',
        Icons.payments_outlined,
      ),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                onTap: () => Navigator.of(context).pop(kind),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        shape: BoxShape.circle,
                      ),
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

class _FormWrap extends StatelessWidget {
  const _FormWrap({
    required this.children,
    required this.submitLabel,
    required this.onSubmit,
    this.onDelete,
  });

  final List<Widget> children;
  final String submitLabel;
  final VoidCallback onSubmit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.of(context).padding.bottom,
      ),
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
                  BoxShadow(
                    color: p.accent.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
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
          if (onDelete != null) ...[
            const SizedBox(height: 8),
            Pressable(
              onTap: onDelete,
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.danger.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: p.danger,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Sil',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: p.danger,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return _KeyChoiceRow(
      options: [for (final o in options) (o, o)],
      selected: selected,
      onSelect: onSelect,
    );
  }
}

class _KeyChoiceRow extends StatelessWidget {
  const _KeyChoiceRow({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (key, label) in options)
          Pressable(
            onTap: () => onSelect(key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: selected == key ? p.accent : p.accentSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected == key ? p.onAccent : p.accent,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SegBtn extends StatelessWidget {
  const _SegBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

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

/// "Etiket + seçili değer" satırı; değere dokununca [onTap] çalışır.
class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.icon = Icons.calendar_today_rounded,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      children: [
        Text(label, style: AppText.label(p)),
        const SizedBox(width: 12),
        Pressable(
          onTap: onTap,
          child: Pill(
            value,
            icon: icon,
            bg: p.accentSoft,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

Future<DateTime?> _pickDate(BuildContext context, DateTime initial) {
  final now = DateTime.now();
  final first = DateTime(now.year - 5);
  final last = DateTime(now.year + 10);
  final init = initial.isBefore(first)
      ? first
      : (initial.isAfter(last) ? last : initial);
  return showDatePicker(
    context: context,
    initialDate: init,
    firstDate: first,
    lastDate: last,
  );
}

String _dateLabel(DateTime d, DateTime now) {
  if (Fmt.isSameDay(d, now)) return 'Bugün';
  if (Fmt.isSameDay(d, DateTime(now.year, now.month, now.day + 1))) {
    return 'Yarın';
  }
  return Fmt.longDate(d);
}

Widget? _errorWidget(BuildContext context, String? message) {
  if (message == null) return null;
  return Padding(
    padding: const EdgeInsets.only(top: 8, left: 4),
    child: Text(
      message,
      style: AppText.caption(context.pal).copyWith(color: context.pal.danger),
    ),
  );
}

// ── Görev formu ──────────────────────────────────────────

Future<void> showTaskForm(
  BuildContext context, {
  TaskItem? existing,
  DateTime? initialDate,
  String? projectId,
}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null ? 'Yeni görev' : 'Görevi düzenle',
    subtitle: existing == null
        ? 'Öncelik ve son tarih ana ekrandaki özeti besler.'
        : 'Değişiklikler ana ekrana anında yansır.',
    builder: (_) => _TaskForm(
      existing: existing,
      initialDate: initialDate,
      initialProjectId: projectId,
    ),
  );
}

class _TaskForm extends ConsumerStatefulWidget {
  const _TaskForm({this.existing, this.initialDate, this.initialProjectId});

  final TaskItem? existing;
  final DateTime? initialDate;
  final String? initialProjectId;

  @override
  ConsumerState<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<_TaskForm> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late String _priority;
  late String _due;
  DateTime? _pickedDate;
  late String _projectId;
  late String _estimate;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _title = TextEditingController(text: e?.title ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _priority = switch (e?.priority ?? 1) {
      2 => 'Yüksek',
      0 => 'Düşük',
      _ => 'Orta',
    };
    _projectId = e?.projectId ?? widget.initialProjectId ?? '';
    _estimate = e?.estimateMin == null ? 'Yok' : '${e!.estimateMin} dk';
    final due = e?.dueAt ?? widget.initialDate;
    if (due == null) {
      _due = 'Bugün';
    } else {
      final d = Fmt.dateOnly(due);
      final diff = d.difference(today).inDays;
      if (diff == 0) {
        _due = 'Bugün';
      } else if (diff == 1) {
        _due = 'Yarın';
      } else if (diff == 3) {
        _due = 'Bu hafta';
      } else {
        _due = 'Tarih seç';
        _pickedDate = d;
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  DateTime? _computeDue(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (_due) {
      'Bugün' => today.add(const Duration(hours: 18)),
      'Yarın' => today.add(const Duration(days: 1, hours: 18)),
      'Bu hafta' => today.add(const Duration(days: 3, hours: 18)),
      'Tarih seç' =>
        _pickedDate == null
            ? null
            : DateTime(
                _pickedDate!.year,
                _pickedDate!.month,
                _pickedDate!.day,
                18,
              ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final e = widget.existing;
    final now = DateTime.now();
    final projects =
        ref.watch(homeDataProvider).value?.projects ?? const <ProjectItem>[];
    final estimates = <String>[
      'Yok',
      '15 dk',
      '30 dk',
      '45 dk',
      '60 dk',
      '90 dk',
    ];
    if (!estimates.contains(_estimate)) estimates.add(_estimate);
    final projectOptions = <(String, String)>[
      ('', 'Proje yok'),
      for (final pr in projects) (pr.id, pr.name),
    ];

    return _FormWrap(
      submitLabel: e == null ? 'Görevi ekle' : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final title = _title.text.trim();
        if (title.isEmpty) return;
        final priority = switch (_priority) {
          'Yüksek' => 2,
          'Düşük' => 0,
          _ => 1,
        };
        final dueAt = _computeDue(now);
        final estimateMin = _estimate == 'Yok'
            ? null
            : int.tryParse(_estimate.split(' ').first);
        final projectId = _projectId.isEmpty ? null : _projectId;
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addTask(
                  title: title,
                  notes: _notes.text.trim(),
                  priority: priority,
                  dueAt: dueAt,
                  estimateMin: estimateMin,
                  projectId: projectId,
                )
              : repo.updateTask(
                  e.id,
                  title: title,
                  notes: _notes.text.trim(),
                  priority: priority,
                  dueAt: dueAt,
                  estimateMin: estimateMin,
                  projectId: projectId,
                ),
          toast: e == null ? 'Görev eklendi' : 'Görev güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteTask(e.id),
              toast: 'Görev silindi',
              undoLabel: 'Görev silindi',
              pop: true,
            ),
      children: [
        GlassField(
          controller: _title,
          hint: 'Örn. Sunum taslağını bitir',
          autofocus: e == null,
        ),
        const SizedBox(height: 12),
        GlassField(controller: _notes, hint: 'Not (isteğe bağlı)', maxLines: 3),
        const SizedBox(height: 16),
        Text('Öncelik', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: const ['Düşük', 'Orta', 'Yüksek'],
          selected: _priority,
          onSelect: (v) => setState(() => _priority = v),
        ),
        const SizedBox(height: 16),
        Text('Son tarih', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: const [
            'Bugün',
            'Yarın',
            'Bu hafta',
            'Tarih seç',
            'Tarih yok',
          ],
          selected: _due,
          onSelect: (v) async {
            if (v == 'Tarih seç') {
              final picked = await _pickDate(context, _pickedDate ?? now);
              if (picked != null) {
                setState(() {
                  _due = 'Tarih seç';
                  _pickedDate = Fmt.dateOnly(picked);
                });
              }
            } else {
              setState(() => _due = v);
            }
          },
        ),
        if (_due == 'Tarih seç' && _pickedDate != null) ...[
          const SizedBox(height: 8),
          Text(
            'Seçili tarih: ${Fmt.longDate(_pickedDate!)}',
            style: AppText.caption(p),
          ),
        ],
        const SizedBox(height: 16),
        Text('Tahmini süre', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: estimates,
          selected: _estimate,
          onSelect: (v) => setState(() => _estimate = v),
        ),
        if (projectOptions.length > 1) ...[
          const SizedBox(height: 16),
          Text('Proje', style: AppText.label(p)),
          const SizedBox(height: 8),
          _KeyChoiceRow(
            options: projectOptions,
            selected: _projectId,
            onSelect: (v) => setState(() => _projectId = v),
          ),
        ],
      ],
    );
  }
}

// ── Etkinlik formu ───────────────────────────────────────

Future<void> showEventForm(
  BuildContext context, {
  EventItem? existing,
  DateTime? initialDate,
}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null ? 'Yeni etkinlik' : 'Etkinliği düzenle',
    subtitle: existing == null
        ? 'Takvime ve günün programına eklenir.'
        : 'Saat, tür ve konum güncellenebilir.',
    builder: (_) => _EventForm(existing: existing, initialDate: initialDate),
  );
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm({this.existing, this.initialDate});

  final EventItem? existing;
  final DateTime? initialDate;

  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<_EventForm> {
  late final TextEditingController _title;
  late final TextEditingController _location;
  late final TextEditingController _notes;
  late DateTime _date;
  late TimeOfDay _start;
  late int _durationMin;
  late String _kind;

  static const _kinds = <(String, String)>[
    ('work', 'İş'),
    ('person', 'Kişi'),
    ('health', 'Sağlık'),
    ('finance', 'Finans'),
    ('project', 'Proje'),
    ('education', 'Eğitim'),
    ('other', 'Diğer'),
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _location = TextEditingController(text: e?.location ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    final next = DateTime.now().add(const Duration(hours: 1));
    _date = e != null
        ? Fmt.dateOnly(e.startAt)
        : Fmt.dateOnly(widget.initialDate ?? DateTime.now());
    _start = e != null
        ? TimeOfDay(hour: e.startAt.hour, minute: e.startAt.minute)
        : TimeOfDay(hour: next.hour, minute: 0);
    _durationMin = e?.duration.inMinutes ?? 60;
    _kind = _kinds.any((k) => k.$1 == e?.kind) ? e!.kind : 'other';
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final e = widget.existing;
    final now = DateTime.now();
    final durations = <int>[30, 45, 60, 90, 120];
    if (!durations.contains(_durationMin)) {
      durations.add(_durationMin);
      durations.sort();
    }

    return _FormWrap(
      submitLabel: e == null ? 'Takvime ekle' : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final title = _title.text.trim();
        if (title.isEmpty) return;
        final start = DateTime(
          _date.year,
          _date.month,
          _date.day,
          _start.hour,
          _start.minute,
        );
        final end = start.add(Duration(minutes: _durationMin));
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addEvent(
                  title: title,
                  startAt: start,
                  endAt: end,
                  kind: _kind,
                  location: _location.text.trim(),
                  notes: _notes.text.trim(),
                )
              : repo.updateEvent(
                  e.id,
                  title: title,
                  startAt: start,
                  endAt: end,
                  kind: _kind,
                  location: _location.text.trim(),
                  notes: _notes.text.trim(),
                ),
          toast: e == null
              ? 'Etkinlik takvime eklendi'
              : 'Etkinlik güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteEvent(e.id),
              toast: 'Etkinlik silindi',
              undoLabel: 'Etkinlik silindi',
              pop: true,
            ),
      children: [
        GlassField(
          controller: _title,
          hint: 'Örn. Ekiple haftalık toplantı',
          autofocus: e == null,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _PickerRow(
              label: 'Tarih',
              value: _dateLabel(_date, now),
              onTap: () async {
                final picked = await _pickDate(context, _date);
                if (picked != null) {
                  setState(() => _date = Fmt.dateOnly(picked));
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        _PickerRow(
          label: 'Başlangıç',
          value:
              '${_start.hour.toString().padLeft(2, '0')}:${_start.minute.toString().padLeft(2, '0')}',
          icon: Icons.schedule_rounded,
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: _start,
            );
            if (picked != null) setState(() => _start = picked);
          },
        ),
        const SizedBox(height: 16),
        Text('Süre', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: [for (final d in durations) '$d dk'],
          selected: '$_durationMin dk',
          onSelect: (v) =>
              setState(() => _durationMin = int.parse(v.split(' ').first)),
        ),
        const SizedBox(height: 16),
        Text('Tür', style: AppText.label(p)),
        const SizedBox(height: 8),
        _KeyChoiceRow(
          options: _kinds,
          selected: _kind,
          onSelect: (v) => setState(() => _kind = v),
        ),
        const SizedBox(height: 16),
        GlassField(controller: _location, hint: 'Konum (isteğe bağlı)'),
        const SizedBox(height: 12),
        GlassField(controller: _notes, hint: 'Not (isteğe bağlı)', maxLines: 3),
      ],
    );
  }
}

// ── Not formu ────────────────────────────────────────────

Future<void> showNoteForm(BuildContext context, {NoteItem? existing}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null ? 'Yeni not' : 'Notu düzenle',
    subtitle: existing == null
        ? 'Hızlı not, fikir veya günlük kaydı.'
        : '${existing.folder.isEmpty ? 'Notlar' : existing.folder} · ${Fmt.longDate(existing.updatedAt)}',
    builder: (_) => _NoteForm(existing: existing),
  );
}

class _NoteForm extends ConsumerStatefulWidget {
  const _NoteForm({this.existing});

  final NoteItem? existing;

  @override
  ConsumerState<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends ConsumerState<_NoteForm> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  late String _folder;
  late bool _pinned;

  static const _folders = [
    'Fikirler',
    'Günlük',
    'İş',
    'Araştırma',
    'Finans',
    'Projeler',
    'Hedefler',
    'Kitaplık',
    'Kişiler',
    'Notlar',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _body = TextEditingController(text: e?.body ?? '');
    _folder = (e == null || e.folder.isEmpty) ? 'Fikirler' : e.folder;
    _pinned = e?.pinned ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  static String _kindFor(String folder) => switch (folder) {
    'Günlük' => 'journal',
    'İş' => 'meeting',
    'Araştırma' || 'Finans' => 'research',
    'Projeler' => 'project',
    'Hedefler' => 'goal',
    'Kitaplık' => 'reading',
    'Kişiler' => 'people',
    _ => 'quick',
  };

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final e = widget.existing;
    final folders = <String>[..._folders];
    if (!folders.contains(_folder)) folders.add(_folder);

    return _FormWrap(
      submitLabel: e == null ? 'Notu kaydet' : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final title = _title.text.trim();
        if (title.isEmpty) return;
        final body = _body.text.trim();
        final kind = (e != null && e.folder == _folder)
            ? e.kind
            : _kindFor(_folder);
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addNote(
                  title: title,
                  body: body,
                  folder: _folder,
                  kind: kind,
                  pinned: _pinned,
                )
              : repo.updateNote(
                  e.id,
                  title: title,
                  body: body,
                  folder: _folder,
                  kind: kind,
                  pinned: _pinned,
                ),
          toast: e == null ? 'Not kaydedildi' : 'Not güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteNote(e.id),
              toast: 'Not silindi',
              undoLabel: 'Not silindi',
              pop: true,
            ),
      children: [
        GlassField(
          controller: _title,
          hint: 'Not başlığı',
          autofocus: e == null,
        ),
        const SizedBox(height: 12),
        GlassField(controller: _body, hint: 'Notun içeriği…', maxLines: 8),
        const SizedBox(height: 16),
        Text('Klasör', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: folders,
          selected: _folder,
          onSelect: (v) => setState(() => _folder = v),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text('Sabitleme', style: AppText.label(p)),
            const SizedBox(width: 12),
            Pressable(
              onTap: () => setState(() => _pinned = !_pinned),
              child: Pill(
                _pinned ? 'Sabitlendi' : 'Sabitle',
                icon: Icons.push_pin_rounded,
                bg: _pinned ? p.accent : p.accentSoft,
                fg: _pinned ? p.onAccent : p.accent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                fontSize: 13.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Sabitlenen notlar listenin en üstünde görünür.',
          style: AppText.caption(p),
        ),
      ],
    );
  }
}

// ── İşlem formu ──────────────────────────────────────────

Future<void> showTransactionForm(
  BuildContext context, {
  TransactionItem? existing,
}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null ? 'Harcama / Gelir' : 'İşlemi düzenle',
    subtitle: existing == null
        ? 'Finans özeti ve net servet anında güncellenir.'
        : 'Tutar veya hesap değişirse bakiye otomatik düzeltilir.',
    builder: (_) => _TransactionForm(existing: existing),
  );
}

class _TransactionForm extends ConsumerStatefulWidget {
  const _TransactionForm({this.existing});

  final TransactionItem? existing;

  @override
  ConsumerState<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<_TransactionForm> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late bool _expense;
  late String _category;
  late String _accountId;
  late DateTime _date;
  String? _error;

  static const _expenseCats = [
    'Market',
    'Ulaşım',
    'Yemek',
    'Fatura',
    'Faturalar',
    'Kira',
    'Eğlence',
    'Sağlık',
    'Diğer',
  ];
  static const _incomeCats = ['Maaş', 'Ek gelir', 'Faiz', 'Diğer'];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amount = TextEditingController(
      text: e == null ? '' : Fmt.moneyInput(e.amountMinor),
    );
    _note = TextEditingController(text: e?.note ?? '');
    _expense = e == null || !e.isIncome;
    _category =
        e?.category ?? (_expense ? _expenseCats.first : _incomeCats.first);
    _accountId = e?.accountId ?? '';
    _date = e == null
        ? Fmt.dateOnly(DateTime.now())
        : Fmt.dateOnly(e.occurredAt);
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final e = widget.existing;
    final now = DateTime.now();
    final accounts =
        ref.watch(homeDataProvider).value?.finance.accounts ??
        const <AccountItem>[];
    final cats = <String>[...(_expense ? _expenseCats : _incomeCats)];
    if (!cats.contains(_category)) cats.add(_category);
    final accountOptions = <(String, String)>[
      for (final a in accounts) (a.id, a.name),
    ];
    if (_accountId.isNotEmpty && !accounts.any((a) => a.id == _accountId)) {
      accountOptions.add((_accountId, 'Diğer hesap'));
    }

    return _FormWrap(
      submitLabel: e == null
          ? (_expense ? 'Gideri kaydet' : 'Geliri kaydet')
          : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final amount = Fmt.parseMinor(_amount.text);
        if (amount == null || amount <= 0) {
          setState(
            () => _error = 'Geçerli bir tutar gir (ör. 250 veya 1.250,50).',
          );
          return;
        }
        final occurredAt = DateTime(
          _date.year,
          _date.month,
          _date.day,
          e?.occurredAt.hour ?? 12,
          e?.occurredAt.minute ?? 0,
        );
        final kind = _expense ? 'expense' : 'income';
        final accountId = _accountId.isEmpty ? null : _accountId;
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addTransaction(
                  kind: kind,
                  category: _category,
                  amountMinor: amount,
                  note: _note.text.trim(),
                  occurredAt: occurredAt,
                  accountId: accountId,
                )
              : repo.updateTransaction(
                  e.id,
                  kind: kind,
                  category: _category,
                  amountMinor: amount,
                  note: _note.text.trim(),
                  occurredAt: occurredAt,
                  accountId: accountId,
                ),
          toast: e == null
              ? (_expense ? 'Gider kaydedildi' : 'Gelir kaydedildi')
              : 'İşlem güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteTransaction(e.id),
              toast: 'İşlem silindi',
              undoLabel: 'İşlem silindi',
              pop: true,
            ),
      children: [
        Row(
          children: [
            Expanded(
              child: _SegBtn(
                label: 'Gider',
                selected: _expense,
                onTap: () => setState(() {
                  _expense = true;
                  _category = _expenseCats.first;
                }),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SegBtn(
                label: 'Gelir',
                selected: !_expense,
                onTap: () => setState(() {
                  _expense = false;
                  _category = _incomeCats.first;
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        GlassField(
          controller: _amount,
          hint: 'Tutar (₺)',
          autofocus: e == null,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          prefixIcon: Icons.currency_lira_rounded,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        ?_errorWidget(context, _error),
        const SizedBox(height: 16),
        Text('Kategori', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: cats,
          selected: _category,
          onSelect: (v) => setState(() => _category = v),
        ),
        const SizedBox(height: 16),
        GlassField(controller: _note, hint: 'Açıklama (isteğe bağlı)'),
        const SizedBox(height: 16),
        _PickerRow(
          label: 'Tarih',
          value: _dateLabel(_date, now),
          onTap: () async {
            final picked = await _pickDate(context, _date);
            if (picked != null) setState(() => _date = Fmt.dateOnly(picked));
          },
        ),
        if (accountOptions.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Hesap', style: AppText.label(p)),
          const SizedBox(height: 8),
          _KeyChoiceRow(
            options: accountOptions,
            selected: _accountId.isEmpty && accountOptions.isNotEmpty
                ? accountOptions.first.$1
                : _accountId,
            onSelect: (v) => setState(() => _accountId = v),
          ),
        ],
      ],
    );
  }
}

// ── Alışkanlık formu ─────────────────────────────────────

Future<void> showHabitForm(BuildContext context, {HabitItem? existing}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null ? 'Yeni alışkanlık' : 'Alışkanlığı düzenle',
    subtitle: existing == null
        ? 'Her gün tek dokunuşla işaretle.'
        : 'Hedef haftalık sıklığı belirler.',
    builder: (_) => _HabitForm(existing: existing),
  );
}

class _HabitForm extends ConsumerStatefulWidget {
  const _HabitForm({this.existing});

  final HabitItem? existing;

  @override
  ConsumerState<_HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends ConsumerState<_HabitForm> {
  late final TextEditingController _name;
  late int _target;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _target = (widget.existing?.targetPerWeek ?? 7).clamp(1, 7);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final e = widget.existing;
    return _FormWrap(
      submitLabel: e == null ? 'Alışkanlığı ekle' : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final name = _name.text.trim();
        if (name.isEmpty) return;
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addHabit(name, targetPerWeek: _target)
              : repo.updateHabit(e.id, name: name, targetPerWeek: _target),
          toast: e == null ? 'Alışkanlık eklendi' : 'Alışkanlık güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteHabit(e.id),
              toast: 'Alışkanlık silindi',
              undoLabel: 'Alışkanlık silindi',
              pop: true,
            ),
      children: [
        GlassField(
          controller: _name,
          hint: 'Örn. 20 sayfa kitap oku',
          autofocus: e == null,
        ),
        const SizedBox(height: 16),
        Text('Haftalık hedef', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: const [
            '1 gün',
            '2 gün',
            '3 gün',
            '4 gün',
            '5 gün',
            '6 gün',
            '7 gün',
          ],
          selected: '$_target gün',
          onSelect: (v) =>
              setState(() => _target = int.parse(v.split(' ').first)),
        ),
        const SizedBox(height: 10),
        Text(
          'Alışkanlık bugünden itibaren takip edilir; ana ekranda tek dokunuşla işaretlenir.',
          style: AppText.caption(p),
        ),
      ],
    );
  }
}

// ── Hedef formu ──────────────────────────────────────────

const _goalHorizons = <(String, String)>[
  ('monthly', 'Bu ay'),
  ('yearly', 'Bu yıl'),
  ('three_year', '3 yıl'),
  ('five_year', '5 yıl'),
];

const _goalCategories = <(String, String)>[
  ('personal', 'Kişisel'),
  ('career', 'Kariyer'),
  ('learning', 'Öğrenme'),
  ('finance', 'Finans'),
  ('health', 'Sağlık'),
  ('relations', 'İlişkiler'),
];

Future<void> showGoalForm(BuildContext context, {GoalItem? existing}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null ? 'Yeni hedef' : 'Hedefi düzenle',
    subtitle: existing == null
        ? 'Uzun vadeli hedefler Analiz ekranında izlenir.'
        : 'İlerlemeyi buradan güncelleyebilirsin.',
    builder: (_) => _GoalForm(existing: existing),
  );
}

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({this.existing});

  final GoalItem? existing;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> {
  late final TextEditingController _title;
  late String _horizon;
  late String _category;
  late double _progress;
  DateTime? _targetDate;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _horizon = e?.horizon ?? 'yearly';
    _category = e?.category ?? 'personal';
    _progress = (e?.progress ?? 0).clamp(0, 100).toDouble();
    _targetDate = e?.targetDate == null ? null : Fmt.dateOnly(e!.targetDate!);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final e = widget.existing;
    final horizons = <(String, String)>[..._goalHorizons];
    if (!horizons.any((h) => h.$1 == _horizon)) {
      horizons.add((_horizon, _horizon));
    }
    final categories = <(String, String)>[..._goalCategories];
    if (!categories.any((c) => c.$1 == _category)) {
      categories.add((_category, _category));
    }
    final rounded = _progress.round();
    final presets = const [0, 25, 50, 75, 100];
    final presetOptions = presets.map((v) => '$v').toList();
    final selectedPreset = presets.contains(rounded) ? '$rounded' : '';

    return _FormWrap(
      submitLabel: e == null ? 'Hedefi ekle' : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final title = _title.text.trim();
        if (title.isEmpty) return;
        final progress = _progress.round().clamp(0, 100);
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addGoal(
                  title,
                  horizon: _horizon,
                  category: _category,
                  progress: progress,
                  targetDate: _targetDate,
                )
              : repo.updateGoal(
                  e.id,
                  title: title,
                  horizon: _horizon,
                  progress: progress,
                  category: _category,
                  targetDate: _targetDate,
                ),
          toast: e == null ? 'Hedef eklendi' : 'Hedef güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteGoal(e.id),
              toast: 'Hedef silindi',
              undoLabel: 'Hedef silindi',
              pop: true,
            ),
      children: [
        GlassField(
          controller: _title,
          hint: 'Örn. Bu yıl 24 kitap oku',
          autofocus: e == null,
        ),
        const SizedBox(height: 16),
        Text('Ufuk', style: AppText.label(p)),
        const SizedBox(height: 8),
        _KeyChoiceRow(
          options: horizons,
          selected: _horizon,
          onSelect: (v) => setState(() => _horizon = v),
        ),
        const SizedBox(height: 16),
        Text('Kategori', style: AppText.label(p)),
        const SizedBox(height: 8),
        _KeyChoiceRow(
          options: categories,
          selected: _category,
          onSelect: (v) => setState(() => _category = v),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text('İlerleme', style: AppText.label(p)),
            const Spacer(),
            Text(
              '%$rounded',
              style: AppText.value(p, size: 20, color: p.accent),
            ),
          ],
        ),
        Slider(
          value: _progress.clamp(0, 100),
          min: 0,
          max: 100,
          divisions: 20,
          label: '%$rounded',
          onChanged: (v) => setState(() => _progress = v.roundToDouble()),
        ),
        _ChoiceRow(
          options: presetOptions,
          selected: selectedPreset,
          onSelect: (v) => setState(() => _progress = double.parse(v)),
        ),
        const SizedBox(height: 16),
        _PickerRow(
          label: 'Hedef tarih',
          value: _targetDate == null
              ? 'Tarih seç'
              : Fmt.shortDate(_targetDate!),
          onTap: () async {
            final picked = await _pickDate(
              context,
              _targetDate ?? DateTime.now().add(const Duration(days: 30)),
            );
            if (picked != null) {
              setState(() => _targetDate = Fmt.dateOnly(picked));
            }
          },
        ),
        if (_targetDate != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Pill(
              'Tarihi kaldır',
              onTap: () => setState(() => _targetDate = null),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Proje & kilometre taşı formları ──────────────────────

Future<void> showProjectForm(BuildContext context, {ProjectItem? existing}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null ? 'Yeni proje' : 'Projeyi düzenle',
    subtitle: existing == null
        ? 'Kilometre taşlarıyla ilerlemeyi takip et.'
        : 'Ad, açıklama ve teslim tarihini güncelle.',
    builder: (_) => _ProjectForm(existing: existing),
  );
}

class _ProjectForm extends ConsumerStatefulWidget {
  const _ProjectForm({this.existing});

  final ProjectItem? existing;

  @override
  ConsumerState<_ProjectForm> createState() => _ProjectFormState();
}

class _ProjectFormState extends ConsumerState<_ProjectForm> {
  late final TextEditingController _name;
  late final TextEditingController _desc;
  DateTime? _dueAt;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _desc = TextEditingController(text: widget.existing?.description ?? '');
    _dueAt = widget.existing?.dueAt == null
        ? null
        : Fmt.dateOnly(widget.existing!.dueAt!);
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final e = widget.existing;
    return _FormWrap(
      submitLabel: e == null ? 'Projeyi ekle' : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final name = _name.text.trim();
        if (name.isEmpty) return;
        final due = _dueAt == null
            ? null
            : DateTime(_dueAt!.year, _dueAt!.month, _dueAt!.day, 18);
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addProject(
                  name: name,
                  description: _desc.text.trim(),
                  dueAt: due,
                )
              : repo.updateProject(
                  e.id,
                  name: name,
                  description: _desc.text.trim(),
                  dueAt: due,
                ),
          toast: e == null ? 'Proje eklendi' : 'Proje güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteProject(e.id),
              toast: 'Proje silindi',
              undoLabel: 'Proje silindi',
              pop: true,
            ),
      children: [
        GlassField(
          controller: _name,
          hint: 'Örn. Ev yenileme',
          autofocus: e == null,
        ),
        const SizedBox(height: 12),
        GlassField(
          controller: _desc,
          hint: 'Kısa açıklama (isteğe bağlı)',
          maxLines: 3,
        ),
        const SizedBox(height: 16),
        _PickerRow(
          label: 'Teslim tarihi',
          value: _dueAt == null ? 'Tarih seç' : Fmt.shortDate(_dueAt!),
          onTap: () async {
            final picked = await _pickDate(
              context,
              _dueAt ?? DateTime.now().add(const Duration(days: 30)),
            );
            if (picked != null) setState(() => _dueAt = Fmt.dateOnly(picked));
          },
        ),
        if (_dueAt != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Pill(
              'Tarihi kaldır',
              onTap: () => setState(() => _dueAt = null),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'Projeye bağlı görevler Planlama ekranından eklenebilir.',
          style: AppText.caption(p),
        ),
      ],
    );
  }
}

Future<void> showMilestoneForm(
  BuildContext context, {
  required String projectId,
  MilestoneItem? existing,
}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null
        ? 'Yeni kilometre taşı'
        : 'Kilometre taşını düzenle',
    subtitle: 'Projenin sonraki adımı ana ekranda görünür.',
    builder: (_) => _MilestoneForm(projectId: projectId, existing: existing),
  );
}

class _MilestoneForm extends ConsumerStatefulWidget {
  const _MilestoneForm({required this.projectId, this.existing});

  final String projectId;
  final MilestoneItem? existing;

  @override
  ConsumerState<_MilestoneForm> createState() => _MilestoneFormState();
}

class _MilestoneFormState extends ConsumerState<_MilestoneForm> {
  late final TextEditingController _title;
  DateTime? _dueAt;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.existing?.title ?? '');
    _dueAt = widget.existing?.dueAt == null
        ? null
        : Fmt.dateOnly(widget.existing!.dueAt!);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.existing;
    return _FormWrap(
      submitLabel: e == null ? 'Kilometre taşı ekle' : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final title = _title.text.trim();
        if (title.isEmpty) return;
        final due = _dueAt == null
            ? null
            : DateTime(_dueAt!.year, _dueAt!.month, _dueAt!.day);
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addMilestone(widget.projectId, title: title, dueAt: due)
              : repo.updateMilestone(e.id, title: title, dueAt: due),
          toast: e == null
              ? 'Kilometre taşı eklendi'
              : 'Kilometre taşı güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteMilestone(e.id),
              toast: 'Kilometre taşı silindi',
              undoLabel: 'Kilometre taşı silindi',
              pop: true,
            ),
      children: [
        GlassField(
          controller: _title,
          hint: 'Örn. Mutfak dolabı montajı',
          autofocus: e == null,
        ),
        const SizedBox(height: 16),
        _PickerRow(
          label: 'Tarih',
          value: _dueAt == null ? 'Tarih seç' : Fmt.longDate(_dueAt!),
          onTap: () async {
            final picked = await _pickDate(
              context,
              _dueAt ?? DateTime.now().add(const Duration(days: 14)),
            );
            if (picked != null) setState(() => _dueAt = Fmt.dateOnly(picked));
          },
        ),
        if (_dueAt != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Pill(
              'Tarihi kaldır',
              onTap: () => setState(() => _dueAt = null),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Hesap formu ──────────────────────────────────────────

const _accountKinds = <(String, String)>[
  ('checking', 'Vadesiz'),
  ('savings', 'Birikim'),
  ('cash', 'Nakit'),
  ('credit_card', 'Kredi kartı'),
  ('investment', 'Yatırım'),
  ('gold', 'Altın'),
  ('property', 'Gayrimenkul'),
  ('other', 'Diğer'),
];

Future<void> showAccountForm(BuildContext context, {AccountItem? existing}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null ? 'Yeni hesap' : 'Hesabı düzenle',
    subtitle: 'Hesap bakiyeleri net serveti oluşturur.',
    builder: (_) => _AccountForm(existing: existing),
  );
}

class _AccountForm extends ConsumerStatefulWidget {
  const _AccountForm({this.existing});

  final AccountItem? existing;

  @override
  ConsumerState<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<_AccountForm> {
  late final TextEditingController _name;
  late final TextEditingController _balance;
  late String _kind;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _balance = TextEditingController(
      text: e == null ? '' : Fmt.moneyInput(e.balanceMinor),
    );
    _kind = e?.kind ?? 'checking';
  }

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final e = widget.existing;
    final kinds = <(String, String)>[..._accountKinds];
    if (!kinds.any((k) => k.$1 == _kind)) kinds.add((_kind, _kind));

    return _FormWrap(
      submitLabel: e == null ? 'Hesabı ekle' : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final name = _name.text.trim();
        if (name.isEmpty) return;
        final balance = _balance.text.trim().isEmpty
            ? 0
            : Fmt.parseMinor(_balance.text);
        if (balance == null) {
          setState(
            () => _error = 'Geçerli bir bakiye gir (ör. 4.230 veya 4.230,50).',
          );
          return;
        }
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addAccount(name: name, kind: _kind, balanceMinor: balance)
              : repo.updateAccount(
                  e.id,
                  name: name,
                  kind: _kind,
                  balanceMinor: balance,
                ),
          toast: e == null ? 'Hesap eklendi' : 'Hesap güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteAccount(e.id),
              toast: 'Hesap silindi',
              undoLabel: 'Hesap silindi',
              pop: true,
            ),
      children: [
        GlassField(
          controller: _name,
          hint: 'Örn. Vadesiz hesap',
          autofocus: e == null,
        ),
        const SizedBox(height: 12),
        GlassField(
          controller: _balance,
          hint: 'Bakiye (₺)',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefixIcon: Icons.currency_lira_rounded,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        ?_errorWidget(context, _error),
        const SizedBox(height: 16),
        Text('Hesap türü', style: AppText.label(p)),
        const SizedBox(height: 8),
        _KeyChoiceRow(
          options: kinds,
          selected: _kind,
          onSelect: (v) => setState(() => _kind = v),
        ),
        const SizedBox(height: 10),
        Text(
          'Hesabı silmek işlemleri silmez; işlemlerin hesap bağlantısı kaldırılır.',
          style: AppText.caption(p),
        ),
      ],
    );
  }
}

// ── Birikim hedefi formu ─────────────────────────────────

Future<void> showSavingsForm(
  BuildContext context, {
  SavingsGoalItem? existing,
}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null
        ? 'Yeni birikim hedefi'
        : 'Birikim hedefini düzenle',
    subtitle: 'Biriken tutarı güncelledikçe ilerleme çubuğu yenilenir.',
    builder: (_) => _SavingsForm(existing: existing),
  );
}

class _SavingsForm extends ConsumerStatefulWidget {
  const _SavingsForm({this.existing});

  final SavingsGoalItem? existing;

  @override
  ConsumerState<_SavingsForm> createState() => _SavingsFormState();
}

class _SavingsFormState extends ConsumerState<_SavingsForm> {
  late final TextEditingController _name;
  late final TextEditingController _target;
  late final TextEditingController _current;
  DateTime? _dueAt;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _target = TextEditingController(
      text: e == null ? '' : Fmt.moneyInput(e.targetMinor),
    );
    _current = TextEditingController(
      text: e == null ? '' : Fmt.moneyInput(e.currentMinor),
    );
    _dueAt = e?.dueAt == null ? null : Fmt.dateOnly(e!.dueAt!);
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _current.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.existing;
    return _FormWrap(
      submitLabel: e == null ? 'Hedefi ekle' : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final name = _name.text.trim();
        if (name.isEmpty) return;
        final target = Fmt.parseMinor(_target.text);
        final current = _current.text.trim().isEmpty
            ? 0
            : Fmt.parseMinor(_current.text);
        if (target == null || target <= 0) {
          setState(
            () => _error = 'Hedef tutar sıfırdan büyük olmalı (ör. 45.000).',
          );
          return;
        }
        if (current == null) {
          setState(() => _error = 'Biriken tutar geçerli bir sayı olmalı.');
          return;
        }
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addSavingsGoal(
                  name: name,
                  targetMinor: target,
                  currentMinor: current,
                  dueAt: _dueAt,
                )
              : repo.updateSavingsGoal(
                  e.id,
                  name: name,
                  targetMinor: target,
                  currentMinor: current,
                  dueAt: _dueAt,
                ),
          toast: e == null
              ? 'Birikim hedefi eklendi'
              : 'Birikim hedefi güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteSavingsGoal(e.id),
              toast: 'Birikim hedefi silindi',
              undoLabel: 'Birikim hedefi silindi',
              pop: true,
            ),
      children: [
        GlassField(
          controller: _name,
          hint: 'Örn. Tatil birikimi',
          autofocus: e == null,
        ),
        const SizedBox(height: 12),
        GlassField(
          controller: _target,
          hint: 'Hedef tutar (₺)',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefixIcon: Icons.flag_outlined,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: 12),
        GlassField(
          controller: _current,
          hint: 'Biriken tutar (₺)',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefixIcon: Icons.savings_outlined,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        ?_errorWidget(context, _error),
        const SizedBox(height: 16),
        _PickerRow(
          label: 'Hedef tarih',
          value: _dueAt == null ? 'Tarih seç' : Fmt.shortDate(_dueAt!),
          onTap: () async {
            final picked = await _pickDate(
              context,
              _dueAt ?? DateTime.now().add(const Duration(days: 90)),
            );
            if (picked != null) setState(() => _dueAt = Fmt.dateOnly(picked));
          },
        ),
        if (_dueAt != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Pill(
              'Tarihi kaldır',
              onTap: () => setState(() => _dueAt = null),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Borç formu ───────────────────────────────────────────

const _debtKinds = <(String, String)>[
  ('credit_card', 'Kredi kartı'),
  ('loan', 'Kredi'),
  ('installment', 'Taksit'),
  ('personal', 'Kişisel'),
];

Future<void> showDebtForm(BuildContext context, {DebtItem? existing}) {
  return showGlassSheet<void>(
    context: context,
    title: existing == null ? 'Yeni borç' : 'Borcu düzenle',
    subtitle: 'Aylık ödeme tutarı “Yaklaşan ödemeler”e eklenir.',
    builder: (_) => _DebtForm(existing: existing),
  );
}

class _DebtForm extends ConsumerStatefulWidget {
  const _DebtForm({this.existing});

  final DebtItem? existing;

  @override
  ConsumerState<_DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends ConsumerState<_DebtForm> {
  late final TextEditingController _name;
  late final TextEditingController _remaining;
  late final TextEditingController _installment;
  late String _kind;
  late int _dueDay;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _remaining = TextEditingController(
      text: e == null ? '' : Fmt.moneyInput(e.remainingMinor),
    );
    _installment = TextEditingController(
      text: e == null || e.installmentMinor == 0
          ? ''
          : Fmt.moneyInput(e.installmentMinor),
    );
    _kind = e?.kind ?? 'installment';
    _dueDay = (e?.dueDay ?? 1).clamp(1, 28);
  }

  @override
  void dispose() {
    _name.dispose();
    _remaining.dispose();
    _installment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final e = widget.existing;
    final kinds = <(String, String)>[..._debtKinds];
    if (!kinds.any((k) => k.$1 == _kind)) kinds.add((_kind, _kind));
    final days = <int>[1, 5, 10, 15, 20, 25, 28];
    if (!days.contains(_dueDay)) {
      days.add(_dueDay);
      days.sort();
    }

    return _FormWrap(
      submitLabel: e == null ? 'Borcu ekle' : 'Değişiklikleri kaydet',
      onSubmit: () async {
        final name = _name.text.trim();
        if (name.isEmpty) return;
        final remaining = Fmt.parseMinor(_remaining.text);
        final installment = _installment.text.trim().isEmpty
            ? 0
            : Fmt.parseMinor(_installment.text);
        if (remaining == null || remaining <= 0) {
          setState(
            () => _error = 'Kalan tutar sıfırdan büyük olmalı (ör. 6.400).',
          );
          return;
        }
        if (installment == null) {
          setState(() => _error = 'Aylık ödeme geçerli bir sayı olmalı.');
          return;
        }
        await runRepoAction(
          context,
          (repo) => e == null
              ? repo.addDebt(
                  name: name,
                  kind: _kind,
                  remainingMinor: remaining,
                  installmentMinor: installment,
                  dueDay: _dueDay,
                )
              : repo.updateDebt(
                  e.id,
                  name: name,
                  kind: _kind,
                  remainingMinor: remaining,
                  installmentMinor: installment,
                  dueDay: _dueDay,
                ),
          toast: e == null ? 'Borç eklendi' : 'Borç güncellendi',
          pop: true,
        );
      },
      onDelete: e == null
          ? null
          : () => runRepoAction(
              context,
              (repo) => repo.deleteDebt(e.id),
              toast: 'Borç silindi',
              undoLabel: 'Borç silindi',
              pop: true,
            ),
      children: [
        GlassField(
          controller: _name,
          hint: 'Örn. Kredi kartı',
          autofocus: e == null,
        ),
        const SizedBox(height: 12),
        GlassField(
          controller: _remaining,
          hint: 'Kalan borç (₺)',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefixIcon: Icons.account_balance_outlined,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: 12),
        GlassField(
          controller: _installment,
          hint: 'Aylık ödeme (₺, isteğe bağlı)',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefixIcon: Icons.event_repeat_rounded,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        ?_errorWidget(context, _error),
        const SizedBox(height: 16),
        Text('Borç türü', style: AppText.label(p)),
        const SizedBox(height: 8),
        _KeyChoiceRow(
          options: kinds,
          selected: _kind,
          onSelect: (v) => setState(() => _kind = v),
        ),
        const SizedBox(height: 16),
        Text('Ödeme günü (ayın kaçı)', style: AppText.label(p)),
        const SizedBox(height: 8),
        _ChoiceRow(
          options: [for (final d in days) '$d'],
          selected: '$_dueDay',
          onSelect: (v) => setState(() => _dueDay = int.parse(v)),
        ),
      ],
    );
  }
}
