import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../data/backup.dart';
import '../../data/backup_io.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../shared/actions.dart';
import '../shared/quick_add.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final mode = ref.watch(themeModeProvider);
    final home = ref.watch(homeDataProvider).value;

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
            // ── Üst alan ─────────────────────────────────
            Row(
              children: [
                Expanded(child: Text('Profil', style: AppText.pageTitle(p))),
                if (home?.isDemo ?? false) const Pill('Demo'),
              ],
            ),
            const SizedBox(height: 16),

            // ── Kimlik kartı ─────────────────────────────
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LetterAvatar(
                    (home?.userName.isNotEmpty ?? false)
                        ? home!.userName.characters.first.toUpperCase()
                        : 'B',
                    size: 56,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                home?.userName ?? 'Ben',
                                style: AppText.section(p)
                                    .copyWith(fontSize: 19),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Pill(
                              'Adı değiştir',
                              onTap: () => _editName(
                                context,
                                ref,
                                home?.userName ?? 'Ben',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          home == null
                              ? 'Yerel çalışma alanı'
                              : '${home.workspace.name} · yerel, çevrimdışı',
                          style: AppText.caption(p),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (home?.isDemo ?? false) const Pill('Demo veri'),
                            const Pill(
                              'Cihazda saklanır',
                              icon: Icons.lock_outline_rounded,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Görünüm ──────────────────────────────────
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionRow(
                    'Görünüm',
                    subtitle: 'Tema cihazda saklanır',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final (m, label, icon) in [
                        (
                          ThemeMode.system,
                          'Sistem',
                          Icons.brightness_auto_rounded,
                        ),
                        (ThemeMode.light, 'Açık', Icons.light_mode_outlined),
                        (ThemeMode.dark, 'Koyu', Icons.dark_mode_outlined),
                      ])
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: m == ThemeMode.dark ? 0 : 8,
                            ),
                            child: _ThemeChoice(
                              label: label,
                              icon: icon,
                              selected: mode == m,
                              onTap: () =>
                                  ref.read(themeModeProvider.notifier).set(m),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Dashboard profilleri ─────────────────────
            if (home != null && home.profiles.isNotEmpty) ...[
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionRow(
                      'Dashboard profilleri',
                      subtitle: 'Her profilin kendi bileşen düzeni var',
                    ),
                    const SizedBox(height: 10),
                    for (final prof in home.profiles)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Pressable(
                          onTap: () async {
                            final repo = await ref.read(repoProvider.future);
                            await repo.setActiveProfile(prof.id);
                            ref.refreshAll();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('“${prof.name}” profili seçildi'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: prof.id == home.activeProfileId
                                  ? p.accentSoft
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _profileIcon(prof.icon),
                                  size: 19,
                                  color: p.accent,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    prof.name,
                                    style: AppText.cardTitle(p),
                                  ),
                                ),
                                if (prof.id == home.activeProfileId)
                                  const Pill('Aktif')
                                else
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                    color: p.textDim,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── Modüller ─────────────────────────────────
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionRow(
                    'Modüller',
                    subtitle: 'Bu sürümde hazır olanlar ve yol haritası',
                  ),
                  const SizedBox(height: 12),
                  for (final (icon, title, sub, ready) in _modules)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(icon, size: 18, color: p.accent),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: AppText.cardTitle(p)),
                                Text(sub, style: AppText.caption(p)),
                              ],
                            ),
                          ),
                          Pill(
                            ready ? 'Hazır' : 'Yakında',
                            bg: ready ? p.accentSoft : p.card,
                            fg: ready ? p.accent : p.textDim,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Demo verisi ──────────────────────────────
            if (home?.isDemo ?? false)
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionRow(
                      'Demo çalışma alanı',
                      subtitle: 'Örnek verilerle dolu',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Demo verisini temizlediğinde görevler, etkinlikler, notlar, finans kayıtları ve hedefler silinir; '
                      'boş bir kişisel çalışma alanıyla devam edersin.',
                      style: AppText.label(p).copyWith(height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    Pill(
                      'Demo verisini temizle',
                      bg: p.danger.withValues(alpha: 0.12),
                      fg: p.danger,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      onTap: () => _confirmClearDemo(context, ref),
                    ),
                  ],
                ),
              )
            else
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionRow(
                      'Çalışma alanı',
                      subtitle: 'Boş kişisel alan',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Alan artık sadece senin eklediklerini içeriyor. İstersen örnek verilerle yeniden başlayabilirsin.',
                      style: AppText.label(p).copyWith(height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    Pill(
                      'Örnek verileri yeniden yükle',
                      onTap: () => runRepoAction(
                        context,
                        (repo) => repo.reloadDemo(),
                        toast: 'Demo verileri yüklendi',
                        undoLabel: 'Demo verileri yüklendi',
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),

            // ── Yedekleme ────────────────────────────────
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionRow(
                    'Yedekleme',
                    subtitle: 'JSON dosyası olarak sakla veya geri yükle',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tüm çalışma alanların tek bir JSON dosyasına aktarılır. Yedeği başka bir cihazda geri yükleyebilirsin; '
                    'geri yükleme mevcut verilerin yerine geçer ve tek dokunuşla geri alınabilir.',
                    style: AppText.label(p).copyWith(height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill(
                        'Yedeği indir',
                        icon: Icons.download_rounded,
                        onTap: () => _exportBackup(context, ref),
                      ),
                      Pill(
                        'Yedekten geri yükle',
                        icon: Icons.upload_file_rounded,
                        bg: p.accentSoft,
                        fg: p.accent,
                        onTap: () => _importBackup(context, ref),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Hakkında ─────────────────────────────────
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionRow('Hakkında'),
                  const SizedBox(height: 10),
                  Text(
                    'everything. — kişisel yaşam işletim sistemi. Verilerin yalnızca bu cihazda kalır; hesap, bulut ve yapay zekâ servisi yoktur.',
                    style: AppText.label(p).copyWith(height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: const [
                      Pill('Sürüm 1.0.0'),
                      Pill('Türkçe'),
                      Pill('Çevrimdışı'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Hızlı ekle ───────────────────────────────
            GlassCard(
              onTap: () => showQuickAdd(context, ref),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: p.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.add_rounded, color: p.onAccent, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hızlı ekle', style: AppText.cardTitle(p)),
                        Text(
                          'Görev, etkinlik, not, harcama veya alışkanlık',
                          style: AppText.caption(p),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textDim),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _profileIcon(String name) => switch (name) {
    'work' => Icons.work_rounded,
    'savings' => Icons.savings_rounded,
    'person' => Icons.person_rounded,
    'home' => Icons.home_rounded,
    _ => Icons.auto_awesome_rounded,
  };

  static const _modules = <(IconData, String, String, bool)>[
    (Icons.home_rounded, 'Ana ekran', 'Kişiselleştirilebilir dashboard', true),
    (
      Icons.calendar_month_rounded,
      'Planlama',
      'Görevler, takvim, taşınan işler',
      true,
    ),
    (Icons.savings_rounded, 'Finans', 'Net servet, hesaplar, birikim', true),
    (
      Icons.folder_copy_rounded,
      'Projeler',
      'İlerleme ve kilometre taşları',
      true,
    ),
    (
      Icons.query_stats_rounded,
      'Analiz',
      'Brifing ve aylık değerlendirme',
      true,
    ),
    (Icons.sticky_note_2_rounded, 'Notlar', 'Hızlı notlar ve klasörler', true),
    (Icons.people_alt_rounded, 'Kişiler & ilişkiler', 'Faz 2', false),
    (Icons.favorite_rounded, 'Sağlık', 'Faz 3', false),
    (Icons.school_rounded, 'Eğitim & dil', 'Faz 3', false),
  ];
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: selected ? p.onAccent : p.accent),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? p.onAccent : p.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _editName(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final ctrl = TextEditingController(text: current);
  await showGlassSheet<void>(
    context: context,
    title: 'Adını değiştir',
    subtitle: 'Selamlama ve profil kartında görünür.',
    builder: (ctx) => Padding(
      // Klavye kaçışı dıştaki showGlassSheet tarafından zaten uygulanıyor.
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassField(controller: ctrl, hint: 'Adın', autofocus: true),
          const SizedBox(height: 14),
          Pressable(
            onTap: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              final repo = await ref.read(repoProvider.future);
              await repo.setSetting('userName', name);
              ref.refreshAll();
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
            },
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.pal.accent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Kaydet',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final repo = await ref.read(repoProvider.future);
    final json = await repo.exportBackup();
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp =
        '${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}';
    final fileName = 'everything-yedek-$stamp.json';
    final saved = await saveBackup(json, fileName);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          saved == null ? 'Yedek kaydedilemedi.' : 'Yedek indirildi: $saved',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  } catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Yedek indirilemedi: $e'),
        duration: const Duration(seconds: 4),
      ),
    );
  }
}

Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final String? text;
  try {
    text = await pickBackup();
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(
        content: Text('Dosya okunamadı: $e'),
        duration: const Duration(seconds: 4),
      ),
    );
    return;
  }
  if (text == null || text.trim().isEmpty) return;

  DbSnapshot snapshot;
  try {
    snapshot = decodeBackup(text);
  } on BackupException catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text(e.message), duration: const Duration(seconds: 5)),
    );
    return;
  }

  if (!context.mounted) return;
  final p = context.pal;
  await showGlassSheet<void>(
    context: context,
    title: 'Yedeği geri yükle',
    subtitle: 'Yedek içeriği önizlemesi',
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Yedekteki veriler', style: AppText.label(p)),
                const SizedBox(height: 6),
                Text(
                  snapshot.summaryText,
                  style: AppText.body(p).copyWith(height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Geri yüklendiğinde mevcut görevler, notlar, finans kayıtları ve diğer tüm veriler bu yedekteki içerikle değiştirilir. '
            'İşlemden hemen sonra “Geri al” ile eski verilerine dönebilirsin.',
            style: AppText.label(p).copyWith(height: 1.4),
          ),
          const SizedBox(height: 18),
          Pressable(
            onTap: () => runRepoAction(
              ctx,
              (repo) => repo.restoreBackup(text!),
              toast: 'Yedek geri yüklendi',
              undoLabel: 'Yedek geri yüklendi',
              pop: true,
            ),
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Yedekten geri yükle',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Vazgeç', style: AppText.label(p)),
          ),
        ],
      ),
    ),
  );
}

Future<void> _confirmClearDemo(BuildContext context, WidgetRef ref) async {
  final p = context.pal;
  await showGlassSheet<void>(
    context: context,
    title: 'Demo verisini temizle',
    subtitle: 'Boş kişisel çalışma alanına geçilir; istersen geri alabilirsin.',
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tüm örnek görevler, etkinlikler, notlar, finans kayıtları, projeler ve hedefler silinecek. '
            'Boş bir kişisel çalışma alanı oluşturulacak.',
            style: AppText.body(p),
          ),
          const SizedBox(height: 18),
          Pressable(
            onTap: () async {
              await runRepoAction(
                ctx,
                (repo) => repo.clearDemo(),
                toast: 'Demo verileri temizlendi',
                undoLabel: 'Demo verileri temizlendi',
                pop: true,
              );
              if (context.mounted) context.go('/home');
            },
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.danger,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Evet, temizle',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Vazgeç', style: AppText.label(p)),
          ),
        ],
      ),
    ),
  );
}
