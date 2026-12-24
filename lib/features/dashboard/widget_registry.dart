import 'package:material_ui/material_ui.dart';

/// Dashboard'a eklenebilecek bileşenlerin kaydı.
/// Kişiselleştirme ekranı ve ana ekran bu kaydı paylaşır.
class WidgetMeta {
  const WidgetMeta({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.sizes,
    this.defaultSize = 'wide',
    this.variants = const [],
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final List<String> sizes;
  final String defaultSize;
  final List<String> variants;

  bool get isFullWidth => true;
}

const kWidgetRegistry = <String, WidgetMeta>{
  'overview': WidgetMeta(
    id: 'overview',
    title: 'Günün özeti',
    description: 'Tamamlanan, kalan, etkinlik ve günlük ilerleme',
    icon: Icons.donut_large_rounded,
    sizes: ['wide', 'large'],
  ),
  'my_day': WidgetMeta(
    id: 'my_day',
    title: 'Günüm',
    description: 'Yaklaşan etkinlikler ve saatleri',
    icon: Icons.schedule_rounded,
    sizes: ['wide', 'tall', 'large'],
  ),
  'priority_tasks': WidgetMeta(
    id: 'priority_tasks',
    title: 'Öncelikli görevler',
    description: 'Bugün ve yakında yapılacak en önemli işler',
    icon: Icons.task_alt_rounded,
    sizes: ['wide', 'tall', 'large'],
  ),
  'life_glance': WidgetMeta(
    id: 'life_glance',
    title: 'Yaşam özeti',
    description: 'Finans, hedefler, projeler ve alışkanlıklar tek bakışta',
    icon: Icons.grid_view_rounded,
    sizes: ['wide', 'large'],
    variants: ['tiles', 'compact'],
  ),
  'habits': WidgetMeta(
    id: 'habits',
    title: 'Alışkanlıklar',
    description: 'Günlük rutinler ve haftalık devamlılık',
    icon: Icons.autorenew_rounded,
    sizes: ['wide', 'tall', 'large'],
    variants: ['rows', 'dots'],
  ),
  'projects': WidgetMeta(
    id: 'projects',
    title: 'Projeler',
    description: 'Devam eden projelerin ilerlemesi',
    icon: Icons.folder_copy_rounded,
    sizes: ['wide', 'tall'],
  ),
  'upcoming': WidgetMeta(
    id: 'upcoming',
    title: 'Yaklaşanlar',
    description: 'Ödemeler, doğum günleri, teslimler ve etkinlikler',
    icon: Icons.upcoming_rounded,
    sizes: ['wide', 'tall'],
  ),
  'briefing': WidgetMeta(
    id: 'briefing',
    title: 'Günlük brifing',
    description: 'Verinden üretilen kısa özet ve öneriler',
    icon: Icons.auto_awesome_rounded,
    sizes: ['wide', 'large'],
  ),
  'recent_notes': WidgetMeta(
    id: 'recent_notes',
    title: 'Son notlar',
    description: 'Son güncellenen notlar',
    icon: Icons.sticky_note_2_outlined,
    sizes: ['wide', 'tall'],
  ),
};

const kSizeLabels = <String, String>{
  'small': 'Küçük',
  'wide': 'Geniş',
  'tall': 'Uzun',
  'large': 'Büyük',
};

bool isHalfWidth(String size) => size == 'small' || size == 'tall';
