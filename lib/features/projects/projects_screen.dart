import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/format.dart';
import '../home/home_widgets.dart';
import '../shared/actions.dart';
import '../shared/quick_add.dart';

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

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
    final projects = home.projects;
    final avg = projects.isEmpty
        ? 0
        : projects.fold<int>(0, (s, e) => s + e.progress) / projects.length;

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              150 + MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Projeler', style: AppText.pageTitle(p)),
                    ),
                    Pill(
                      'Yeni proje',
                      icon: Icons.add_rounded,
                      onTap: () => showProjectForm(context),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  projects.isEmpty
                      ? 'Henüz proje yok'
                      : '${projects.length} proje · ortalama ilerleme ${Fmt.percent(avg / 100)}',
                  style: AppText.label(p),
                ),
                const SizedBox(height: 16),
                if (projects.isEmpty)
                  GlassCard(
                    child: Column(
                      children: [
                        const EmptyHint(
                          'Henüz proje yok. İlk projeni ekleyip kilometre taşlarıyla takip et.',
                          icon: Icons.folder_copy_outlined,
                        ),
                        const SizedBox(height: 8),
                        Pill(
                          'Proje ekle',
                          icon: Icons.add_rounded,
                          onTap: () => showProjectForm(context),
                        ),
                      ],
                    ),
                  )
                else
                  for (final pr in projects) ...[
                    _ProjectCard(project: pr, now: home.now),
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
            label: 'Yeni proje',
            button: true,
            child: Pressable(
              onTap: () => showProjectForm(context),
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
                child: ExcludeSemantics(
                  child: Icon(Icons.add_rounded, color: p.onAccent, size: 30),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProjectCard extends ConsumerWidget {
  const _ProjectCard({required this.project, required this.now});

  final ProjectItem project;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final doneMilestones = project.milestones.where((m) => m.done).length;
    return GlassCard(
      padding: const EdgeInsets.all(18),
      onTap: () => showProjectSheet(context, project.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.folder_copy_rounded,
                  size: 20,
                  color: p.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(project.name, style: AppText.section(p)),
                    if (project.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        project.description,
                        style: AppText.caption(p),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Fmt.percent(project.progress / 100),
                style: AppText.value(p, size: 20, color: p.accent),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ProgressLine(value: project.progress / 100, height: 7),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.flag_outlined, size: 15, color: p.textDim),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  project.nextMilestone == null
                      ? 'Sonraki adım tanımlı değil'
                      : '${project.nextMilestone}${project.nextMilestoneAt == null ? '' : ' · ${Fmt.daysFromNow(project.nextMilestoneAt!, now)}'}',
                  style: AppText.label(p).copyWith(color: p.text),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (project.dueAt != null) ...[
                const SizedBox(width: 8),
                Text(
                  'Teslim ${Fmt.shortDate(project.dueAt!)}',
                  style: AppText.caption(p),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Pill('${project.openTasks} açık görev', bg: p.accentSoft),
              Pill(
                '${project.doneTasks} tamamlanan',
                bg: p.card,
                fg: p.textDim,
              ),
              if (project.milestones.isNotEmpty)
                Pill(
                  '$doneMilestones/${project.milestones.length} adım',
                  bg: p.card,
                  fg: p.textDim,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> showProjectSheet(BuildContext context, String projectId) {
  return showGlassSheet<void>(
    context: context,
    title: 'Proje detayı',
    subtitle: 'İlerleme, kilometre taşları ve bağlı görevler',
    builder: (_) => _ProjectSheet(projectId: projectId),
  );
}

class _ProjectSheet extends ConsumerStatefulWidget {
  const _ProjectSheet({required this.projectId});

  final String projectId;

  @override
  ConsumerState<_ProjectSheet> createState() => _ProjectSheetState();
}

class _ProjectSheetState extends ConsumerState<_ProjectSheet> {
  double? _dragProgress;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final home = ref.watch(homeDataProvider).value;
    if (home == null) {
      return Padding(
        padding: const EdgeInsets.all(22),
        child: Text('Yükleniyor…', style: AppText.caption(p)),
      );
    }
    ProjectItem? project;
    for (final pr in home.projects) {
      if (pr.id == widget.projectId) {
        project = pr;
        break;
      }
    }
    if (project == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const EmptyHint(
              'Bu proje artık yok. Silinmiş veya geri alınmış olabilir.',
              icon: Icons.folder_off_outlined,
            ),
            const SizedBox(height: 12),
            Pill('Kapat', onTap: () => Navigator.of(context).pop()),
          ],
        ),
      );
    }
    final now = home.now;
    final mine = home.tasks.where((t) => t.projectId == project!.id).toList();
    final progress = _dragProgress ?? project.progress.toDouble();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(project.name, style: AppText.section(p)),
                    if (project.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(project.description, style: AppText.caption(p)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Pill(
                'Düzenle',
                icon: Icons.edit_outlined,
                onTap: () => showProjectForm(context, existing: project),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('İlerleme', style: AppText.label(p)),
              const Spacer(),
              Text(
                Fmt.percent(progress / 100),
                style: AppText.value(p, size: 24, color: p.accent),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Slider(
            value: progress.clamp(0, 100),
            min: 0,
            max: 100,
            divisions: 20,
            label: '%${progress.round()}',
            onChanged: (v) => setState(() => _dragProgress = v.roundToDouble()),
            onChangeEnd: (v) async {
              final value = v.round().clamp(0, 100);
              if (value == project!.progress) {
                setState(() => _dragProgress = null);
                return;
              }
              await runRepoAction(
                context,
                (repo) => repo.setProjectProgress(project!.id, value),
                toast: 'İlerleme %$value olarak güncellendi',
              );
              if (mounted) setState(() => _dragProgress = null);
            },
          ),
          if (project.dueAt != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.event_rounded, size: 15, color: p.textDim),
                const SizedBox(width: 6),
                Text(
                  'Teslim ${Fmt.shortDate(project.dueAt!)} · ${Fmt.daysFromNow(project.dueAt!, now)}',
                  style: AppText.caption(p),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),

          // ── Kilometre taşları ───────────────────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kilometre taşları${project.milestones.isEmpty ? '' : ' (${project.milestones.where((m) => m.done).length}/${project.milestones.length})'}',
                  style: AppText.label(p),
                ),
              ),
              Pill(
                'Ekle',
                icon: Icons.add_rounded,
                onTap: () => showMilestoneForm(context, projectId: project!.id),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (project.milestones.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Henüz kilometre taşı yok. “Ekle” ile projenin adımlarını tanımla.',
                style: AppText.caption(p),
              ),
            )
          else
            for (final m in project.milestones)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: GlassCard(
                  radius: 16,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Pressable(
                        onTap: () => runRepoAction(
                          context,
                          (repo) => repo.toggleMilestone(m.id, !m.done),
                          toast: m.done
                              ? 'Kilometre taşı geri açıldı'
                              : 'Kilometre taşı tamamlandı',
                          undoLabel: 'Kilometre taşı güncellendi',
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: CheckSquare(done: m.done, size: 21, radius: 7),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Pressable(
                          scale: 0.99,
                          onTap: () => showMilestoneForm(
                            context,
                            projectId: project!.id,
                            existing: m,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.title,
                                style: AppText.body(p).copyWith(
                                  color: m.done ? p.textDim : p.text,
                                  decoration: m.done
                                      ? TextDecoration.lineThrough
                                      : null,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (m.dueAt != null)
                                Text(
                                  '${Fmt.shortDate(m.dueAt!)}${m.done ? '' : ' · ${Fmt.daysFromNow(m.dueAt!, now)}'}',
                                  style: AppText.caption(p),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: p.textDim,
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 14),

          // ── Bağlı görevler ──────────────────────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  'Projeye bağlı görevler${mine.isEmpty ? '' : ' (${mine.where((t) => t.done).length}/${mine.length})'}',
                  style: AppText.label(p),
                ),
              ),
              Pill(
                'Görev ekle',
                icon: Icons.add_rounded,
                onTap: () => showTaskForm(context, projectId: project!.id),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (mine.isEmpty)
            Text('Bu projeye bağlı görev yok.', style: AppText.caption(p))
          else
            for (final t in mine)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Pressable(
                      onTap: () => toggleTaskById(ref, t.id, !t.done),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: CheckSquare(done: t.done, size: 20, radius: 6),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Pressable(
                        scale: 0.99,
                        onTap: () => showTaskForm(context, existing: t),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            t.title,
                            style: AppText.body(p).copyWith(
                              color: t.done ? p.textDim : p.text,
                              decoration: t.done
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    if (t.dueAt != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        Fmt.relativeDay(t.dueAt!, now),
                        style: AppText.caption(p),
                      ),
                    ],
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: p.textDim,
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 18),

          // ── Proje işlemleri ─────────────────────────────
          Row(
            children: [
              Expanded(
                child: Pressable(
                  onTap: () => runRepoAction(
                    context,
                    (repo) => repo.deleteProject(project!.id),
                    toast: 'Proje silindi',
                    undoLabel: 'Proje silindi',
                    pop: true,
                  ),
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.danger.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: p.danger,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Projeyi sil',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Proje silinince bağlı görevler korunur, yalnızca proje bağlantısı kaldırılır.',
            style: AppText.caption(p).copyWith(fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
