import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/format.dart';

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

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
    final projects = home.projects;
    final avg = projects.isEmpty ? 0 : projects.fold<int>(0, (s, e) => s + e.progress) / projects.length;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 118 + MediaQuery.of(context).padding.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Projeler', style: AppText.pageTitle(p))),
                Pill('${projects.length} aktif'),
              ],
            ),
            const SizedBox(height: 6),
            Text('Ortalama ilerleme ${Fmt.percent(avg / 100)}', style: AppText.label(p)),
            const SizedBox(height: 16),
            if (projects.isEmpty)
              GlassCard(child: const EmptyHint('Henüz proje yok.'))
            else
              for (final pr in projects) ...[
                _ProjectCard(project: pr, now: home.now, tasks: home.tasks),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.now, required this.tasks});

  final ProjectItem project;
  final DateTime now;
  final List<TaskItem> tasks;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return GlassCard(
      padding: const EdgeInsets.all(18),
      onTap: () => _showProjectSheet(context, project, now, tasks),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(13)),
                child: Icon(Icons.folder_copy_rounded, size: 20, color: p.accent),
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
              Text(Fmt.percent(project.progress / 100), style: AppText.value(p, size: 20, color: p.accent)),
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
                Text('Teslim ${Fmt.shortDate(project.dueAt!)}', style: AppText.caption(p)),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Pill('${project.openTasks} açık görev', bg: p.accentSoft),
              const SizedBox(width: 6),
              Pill('${project.doneTasks} tamamlanan', bg: p.card, fg: p.textDim),
            ],
          ),
        ],
      ),
    );
  }
}

void _showProjectSheet(BuildContext context, ProjectItem project, DateTime now, List<TaskItem> allTasks) {
  final p = context.pal;
  final mine = allTasks.where((t) => t.projectName == project.name).toList();
  showGlassSheet<void>(
    context: context,
    title: project.name,
    subtitle: project.description.isEmpty ? 'Proje detayı' : project.description,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('İlerleme', style: AppText.caption(p)),
                    const SizedBox(height: 6),
                    ProgressLine(value: project.progress / 100, height: 8),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Text(Fmt.percent(project.progress / 100), style: AppText.value(p, size: 26, color: p.accent)),
            ],
          ),
          const SizedBox(height: 18),
          if (project.nextMilestone != null) ...[
            Text('Sonraki kilometre taşı', style: AppText.label(p)),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.flag_outlined, size: 16, color: p.accent),
                const SizedBox(width: 6),
                Expanded(child: Text(project.nextMilestone!, style: AppText.cardTitle(p))),
                if (project.nextMilestoneAt != null)
                  Text(Fmt.daysFromNow(project.nextMilestoneAt!, now), style: AppText.caption(p)),
              ],
            ),
            const SizedBox(height: 18),
          ],
          if (mine.isNotEmpty) ...[
            Text('Projeye bağlı görevler', style: AppText.label(p)),
            const SizedBox(height: 6),
            for (final t in mine)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    CheckSquare(done: t.done, size: 20, radius: 6),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        t.title,
                        style: AppText.body(p).copyWith(
                          color: t.done ? p.textDim : p.text,
                          decoration: t.done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                    if (t.dueAt != null) Text(Fmt.relativeDay(t.dueAt!, now), style: AppText.caption(p)),
                  ],
                ),
              ),
          ],
        ],
      ),
    ),
  );
}
