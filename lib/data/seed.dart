import 'package:drift/drift.dart';

import '../domain/format.dart';
import 'db.dart';

/// Demo çalışma alanı: uygulama ilk açıldığında tüm ekranların canlı
/// görünmesi için gerçekçi, tarihe göre kaydırılmış veri tohumlar.
/// "Demo" rozetiyle işaretlenir; Ayarlar'dan tek dokunuşla temizlenir.
Future<void> seedDemoIfEmpty(AppDatabase db, {DateTime? clock}) async {
  final existing = await db.select(db.workspaces).get();
  if (existing.isNotEmpty) return;

  final now = clock ?? DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime at(int dayOffset, int hour, [int minute = 0]) =>
      DateTime(today.year, today.month, today.day + dayOffset, hour, minute);

  const ws = 'ws_demo';
  await db.batch((batch) {
    // ── Çalışma alanı & ayarlar ──────────────────────────────
    batch.insert(
      db.workspaces,
      WorkspacesCompanion.insert(
        id: ws,
        name: 'Kişisel',
        isDemo: const Value(true),
      ),
    );
    batch.insertAll(db.appSettings, [
      AppSettingsCompanion.insert(key: 'userName', value: 'Ben'),
      AppSettingsCompanion.insert(key: 'activeWorkspaceId', value: ws),
      AppSettingsCompanion.insert(key: 'activeProfileId', value: 'prof_daily'),
      AppSettingsCompanion.insert(key: 'themeMode', value: 'system'),
      AppSettingsCompanion.insert(
        key: 'seededAt',
        value: now.toIso8601String(),
      ),
    ]);

    // ── Kişiler ──────────────────────────────────────────────
    batch.insertAll(db.contacts, [
      ContactsCompanion.insert(
        id: 'c_ayse',
        workspaceId: ws,
        name: 'Ayşe Yılmaz',
        relation: const Value('friend'),
        birthday: Value(at(5, 0, 0)),
        lastContactAt: Value(at(-3, 20)),
      ),
      ContactsCompanion.insert(
        id: 'c_anne',
        workspaceId: ws,
        name: 'Annem',
        relation: const Value('family'),
        birthday: Value(at(18, 0, 0)),
        lastContactAt: Value(at(-4, 19)),
      ),
      ContactsCompanion.insert(
        id: 'c_mehmet',
        workspaceId: ws,
        name: 'Mehmet Kaya',
        relation: const Value('partner'),
        birthday: Value(at(41, 0, 0)),
        lastContactAt: Value(at(-1, 11)),
        notes: const Value('Yatırımcı sunumu için görüşüldü.'),
      ),
      ContactsCompanion.insert(
        id: 'c_elif',
        workspaceId: ws,
        name: 'Elif Demir',
        relation: const Value('work'),
        lastContactAt: Value(at(-2, 15)),
      ),
      ContactsCompanion.insert(
        id: 'c_emre',
        workspaceId: ws,
        name: 'Emre Şahin',
        relation: const Value('friend'),
        birthday: Value(at(9, 0, 0)),
        lastContactAt: Value(at(-12, 21)),
      ),
      ContactsCompanion.insert(
        id: 'c_zeynep',
        workspaceId: ws,
        name: 'Zeynep Arslan',
        relation: const Value('work'),
        lastContactAt: Value(at(-6, 10)),
      ),
      ContactsCompanion.insert(
        id: 'c_baba',
        workspaceId: ws,
        name: 'Babam',
        relation: const Value('family'),
        birthday: Value(at(26, 0, 0)),
        lastContactAt: Value(at(-7, 19)),
      ),
      ContactsCompanion.insert(
        id: 'c_deniz',
        workspaceId: ws,
        name: 'Deniz Aydın',
        relation: const Value('education'),
        lastContactAt: Value(at(-20, 18)),
      ),
    ]);

    // ── Projeler & kilometre taşları ─────────────────────────
    batch.insertAll(db.projects, [
      ProjectsCompanion.insert(
        id: 'p_ev',
        workspaceId: ws,
        name: 'Ev yenileme',
        description: const Value('Mutfak, banyo ve boya işleri.'),
        progress: const Value(64),
        dueAt: Value(at(24, 18)),
        sortOrder: const Value(0),
        updatedAt: Value(at(-1, 20)),
      ),
      ProjectsCompanion.insert(
        id: 'p_yatirim',
        workspaceId: ws,
        name: 'Yatırım portföyü',
        description: const Value(
          'Dağılımı kural tabanlı yönet; yılda iki kez gözden geçir.',
        ),
        progress: const Value(55),
        dueAt: Value(at(30, 18)),
        sortOrder: const Value(1),
        updatedAt: Value(at(-2, 18)),
      ),
      ProjectsCompanion.insert(
        id: 'p_ispanyolca',
        workspaceId: ws,
        name: 'İspanyolca A1',
        description: const Value(
          'Günlük 20 dk çalışma, 6 ay içinde A1 seviyesi.',
        ),
        progress: const Value(28),
        dueAt: Value(at(110, 18)),
        sortOrder: const Value(2),
        updatedAt: Value(at(-3, 9)),
      ),
      ProjectsCompanion.insert(
        id: 'p_is',
        workspaceId: ws,
        name: 'Yeni iş fikri',
        description: const Value(
          'Pazar araştırması, iş planı ve yatırımcı sunumu.',
        ),
        progress: const Value(40),
        dueAt: Value(at(45, 18)),
        sortOrder: const Value(3),
        updatedAt: Value(at(-1, 11)),
      ),
    ]);
    batch.insertAll(db.milestones, [
      MilestonesCompanion.insert(
        id: 'm_ev_1',
        projectId: 'p_ev',
        title: 'Mutfak dolabı montajı',
        dueAt: Value(at(9, 0)),
        sortOrder: const Value(0),
      ),
      MilestonesCompanion.insert(
        id: 'm_ev_2',
        projectId: 'p_ev',
        title: 'Boya ve badana',
        dueAt: Value(at(20, 0)),
        sortOrder: const Value(1),
      ),
      MilestonesCompanion.insert(
        id: 'm_yatirim_1',
        projectId: 'p_yatirim',
        title: 'Portföy dağılımını güncelle',
        dueAt: Value(at(4, 0)),
        sortOrder: const Value(0),
      ),
      MilestonesCompanion.insert(
        id: 'm_isp_1',
        projectId: 'p_ispanyolca',
        title: 'A1 deneme sınavı',
        dueAt: Value(at(35, 0)),
        sortOrder: const Value(0),
      ),
      MilestonesCompanion.insert(
        id: 'm_is_1',
        projectId: 'p_is',
        title: 'Yatırımcı sunumu',
        dueAt: Value(at(12, 0)),
        sortOrder: const Value(0),
      ),
      MilestonesCompanion.insert(
        id: 'm_is_2',
        projectId: 'p_is',
        title: 'Pazar araştırması',
        dueAt: Value(at(-4, 0)),
        done: const Value(true),
        sortOrder: const Value(1),
      ),
    ]);

    // ── Hedefler (ortalama %68) ──────────────────────────────
    batch.insertAll(db.goals, [
      GoalsCompanion.insert(
        id: 'g_is',
        workspaceId: ws,
        title: 'Kendi işini kur',
        horizon: const Value('five_year'),
        category: const Value('career'),
        progress: const Value(60),
        startAt: Value(at(-120, 0)),
        targetDate: Value(at(900, 0)),
      ),
      GoalsCompanion.insert(
        id: 'g_kitap',
        workspaceId: ws,
        title: 'Bu yıl 24 kitap oku',
        horizon: const Value('yearly'),
        category: const Value('learning'),
        progress: const Value(75),
        startAt: Value(at(-200, 0)),
        targetDate: Value(at(180, 0)),
      ),
      GoalsCompanion.insert(
        id: 'g_arac',
        workspaceId: ws,
        title: 'Araç için birikim yap',
        horizon: const Value('three_year'),
        category: const Value('finance'),
        progress: const Value(55),
        targetValue: const Value(90000000),
        currentValue: const Value(49500000),
        targetDate: Value(at(420, 0)),
      ),
      GoalsCompanion.insert(
        id: 'g_ev',
        workspaceId: ws,
        title: 'Ev peşinatı',
        horizon: const Value('five_year'),
        category: const Value('finance'),
        progress: const Value(78),
        targetDate: Value(at(800, 0)),
      ),
      GoalsCompanion.insert(
        id: 'g_saglik',
        workspaceId: ws,
        title: 'Haftada 3 antrenman',
        horizon: const Value('yearly'),
        category: const Value('health'),
        progress: const Value(72),
        targetDate: Value(at(180, 0)),
      ),
    ]);

    // ── Görevler ─────────────────────────────────────────────
    batch.insertAll(db.tasks, [
      TasksCompanion.insert(
        id: 't_kira',
        workspaceId: ws,
        title: 'Kira ödemesini yap',
        priority: const Value(2),
        status: const Value(2),
        dueAt: Value(at(0, 12)),
        estimateMin: const Value(10),
        doneAt: Value(at(0, 9, 10)),
        sortOrder: const Value(0),
      ),
      TasksCompanion.insert(
        id: 't_sunum',
        workspaceId: ws,
        title: 'Sunum taslağını bitir',
        priority: const Value(2),
        status: const Value(0),
        dueAt: Value(at(1, 17)),
        estimateMin: const Value(90),
        projectId: const Value('p_is'),
        sortOrder: const Value(1),
      ),
      TasksCompanion.insert(
        id: 't_anne',
        workspaceId: ws,
        title: 'Annemi ara',
        notes: const Value('Doğum günü planı için konuşulacak.'),
        priority: const Value(1),
        status: const Value(0),
        dueAt: Value(at(0, 20)),
        estimateMin: const Value(15),
        sortOrder: const Value(2),
      ),
      TasksCompanion.insert(
        id: 't_butce_plan',
        workspaceId: ws,
        title: 'Haftalık bütçeyi gözden geçir',
        priority: const Value(1),
        status: const Value(2),
        dueAt: Value(at(0, 15)),
        estimateMin: const Value(20),
        projectId: const Value('p_yatirim'),
        doneAt: Value(at(0, 9, 40)),
        sortOrder: const Value(3),
      ),
      TasksCompanion.insert(
        id: 't_su',
        workspaceId: ws,
        title: 'Su faturasını öde',
        priority: const Value(0),
        status: const Value(2),
        dueAt: Value(at(0, 12)),
        estimateMin: const Value(5),
        doneAt: Value(at(0, 8, 55)),
        sortOrder: const Value(4),
      ),
      TasksCompanion.insert(
        id: 't_kelime',
        workspaceId: ws,
        title: 'İspanyolca kelime tekrarı',
        priority: const Value(1),
        status: const Value(0),
        dueAt: Value(at(0, 21)),
        estimateMin: const Value(20),
        projectId: const Value('p_ispanyolca'),
        sortOrder: const Value(5),
      ),
      TasksCompanion.insert(
        id: 't_butce_rapor',
        workspaceId: ws,
        title: 'Bütçe raporunu hazırla',
        priority: const Value(2),
        status: const Value(0),
        dueAt: Value(at(1, 12)),
        estimateMin: const Value(45),
        projectId: const Value('p_yatirim'),
        sortOrder: const Value(6),
      ),
      // Dünden taşınanlar
      TasksCompanion.insert(
        id: 't_vergi',
        workspaceId: ws,
        title: 'Vergi belgelerini topla',
        priority: const Value(2),
        status: const Value(0),
        dueAt: Value(at(-1, 17)),
        estimateMin: const Value(30),
        sortOrder: const Value(7),
      ),
      TasksCompanion.insert(
        id: 't_gorsel',
        workspaceId: ws,
        title: 'Sunum için görselleri seç',
        priority: const Value(1),
        status: const Value(0),
        dueAt: Value(at(-1, 18)),
        estimateMin: const Value(25),
        projectId: const Value('p_is'),
        sortOrder: const Value(8),
      ),
      // Gelecek hafta
      TasksCompanion.insert(
        id: 't_usta',
        workspaceId: ws,
        title: 'Mutfak dolabı için usta ara',
        priority: const Value(1),
        status: const Value(0),
        dueAt: Value(at(3, 12)),
        estimateMin: const Value(30),
        projectId: const Value('p_ev'),
        sortOrder: const Value(9),
      ),
      TasksCompanion.insert(
        id: 't_fon',
        workspaceId: ws,
        title: 'Fon gider oranlarını karşılaştır',
        priority: const Value(0),
        status: const Value(0),
        dueAt: Value(at(4, 12)),
        estimateMin: const Value(40),
        projectId: const Value('p_yatirim'),
        sortOrder: const Value(10),
      ),
    ]);

    // ── Takvim ───────────────────────────────────────────────
    batch.insertAll(db.calendarEvents, [
      CalendarEventsCompanion.insert(
        id: 'e_1',
        workspaceId: ws,
        title: 'Haftalık plan',
        startAt: at(0, 9),
        endAt: at(0, 9, 30),
        kind: const Value('work'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_2',
        workspaceId: ws,
        title: 'Diş hekimi randevusu',
        startAt: at(0, 10, 30),
        endAt: at(0, 11, 15),
        kind: const Value('health'),
        location: const Value('Klinik'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_3',
        workspaceId: ws,
        title: 'Ayşe ile öğle yemeği',
        startAt: at(0, 13),
        endAt: at(0, 14),
        kind: const Value('person'),
        contactId: const Value('c_ayse'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_4',
        workspaceId: ws,
        title: 'Bütçe gözden geçirme',
        startAt: at(0, 15),
        endAt: at(0, 15, 45),
        kind: const Value('finance'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_5',
        workspaceId: ws,
        title: 'Spor: üst vücut',
        startAt: at(0, 18, 30),
        endAt: at(0, 19, 30),
        kind: const Value('health'),
      ),
      // Haftanın diğer günleri
      CalendarEventsCompanion.insert(
        id: 'e_6',
        workspaceId: ws,
        title: 'Haftalık plan',
        startAt: at(-1, 9),
        endAt: at(-1, 9, 30),
        kind: const Value('work'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_7',
        workspaceId: ws,
        title: 'Koşu',
        startAt: at(-1, 7, 30),
        endAt: at(-1, 8),
        kind: const Value('health'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_8',
        workspaceId: ws,
        title: 'Bütçe raporu sunumu',
        startAt: at(1, 11),
        endAt: at(1, 12),
        kind: const Value('work'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_9',
        workspaceId: ws,
        title: 'İspanyolca dersi',
        startAt: at(2, 19),
        endAt: at(2, 20),
        kind: const Value('education'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_10',
        workspaceId: ws,
        title: 'Ayşe ile kahve',
        startAt: at(3, 16),
        endAt: at(3, 17),
        kind: const Value('person'),
        contactId: const Value('c_ayse'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_11',
        workspaceId: ws,
        title: 'Yatırım fonu incelemesi',
        startAt: at(4, 14),
        endAt: at(4, 15),
        kind: const Value('finance'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_12',
        workspaceId: ws,
        title: 'Ev yenileme keşfi',
        startAt: at(6, 10),
        endAt: at(6, 11, 30),
        kind: const Value('project'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_13',
        workspaceId: ws,
        title: 'Spor: alt vücut',
        startAt: at(-3, 18, 30),
        endAt: at(-3, 19, 30),
        kind: const Value('health'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_14',
        workspaceId: ws,
        title: 'Mehmet ile görüşme',
        startAt: at(-2, 11),
        endAt: at(-2, 12),
        kind: const Value('work'),
        contactId: const Value('c_mehmet'),
      ),
      CalendarEventsCompanion.insert(
        id: 'e_15',
        workspaceId: ws,
        title: 'Kitap okuma',
        startAt: at(-4, 21),
        endAt: at(-4, 21, 45),
        kind: const Value('other'),
      ),
    ]);

    // ── Alışkanlıklar & son 14 günlük kayıt ──────────────────
    const habitSeed = [
      ('h_su', 'Su iç', 'water', true, 7, [1, 1, 1, 1, 1, 1, 1]),
      ('h_kitap', 'Kitap oku', 'book', true, 7, [1, 0, 1, 1, 1, 1, 1]),
      ('h_spor', 'Spor yap', 'fitness', false, 3, [1, 0, 1, 0, 1, 1, 0]),
      (
        'h_degerlendirme',
        'Günlük değerlendirme',
        'journal',
        false,
        7,
        [1, 1, 1, 1, 0, 1, 1],
      ),
      ('h_meditasyon', 'Meditasyon', 'mind', true, 5, [0, 1, 1, 0, 1, 1, 1]),
      ('h_yuruyus', 'Yürüyüş', 'walk', true, 6, [1, 1, 0, 1, 1, 1, 1]),
    ];
    var hIndex = 0;
    for (final (id, name, icon, doneToday, target, pattern) in habitSeed) {
      batch.insert(
        db.habits,
        HabitsCompanion.insert(
          id: id,
          workspaceId: ws,
          name: name,
          icon: Value(icon),
          targetPerWeek: Value(target),
          sortOrder: Value(hIndex++),
        ),
      );
      for (var d = 0; d < 14; d++) {
        final done = d == 0 ? doneToday : pattern[d % 7] == 1;
        if (!done) continue;
        batch.insert(
          db.habitLogs,
          HabitLogsCompanion.insert(
            id: '${id}_$d',
            habitId: id,
            day: Fmt.dayKey(DateTime(today.year, today.month, today.day - d)),
            done: const Value(true),
          ),
        );
      }
    }

    // ── Notlar ───────────────────────────────────────────────
    batch.insertAll(db.notes, [
      NotesCompanion.insert(
        id: 'n_1',
        workspaceId: ws,
        title: 'Ev yenileme — mutfak fikirleri',
        folder: const Value('Projeler'),
        kind: const Value('research'),
        pinned: const Value(true),
        body: const Value(
          'Ada tezgâh, mat beyaz dolaplar, pirinç detaylar. Bütçe: 180.000₺.\n\nİlgili: Ev yenileme projesi.',
        ),
        updatedAt: Value(at(0, 9, 2)),
        createdAt: Value(at(-6, 10)),
      ),
      NotesCompanion.insert(
        id: 'n_2',
        workspaceId: ws,
        title: 'Yatırımcı sunumu — ana mesajlar',
        folder: const Value('İş'),
        kind: const Value('meeting'),
        body: const Value(
          'Problem, çözüm, pazar büyüklüğü, iş modeli, ekip.\n\nMehmet Kaya ile gözden geçirildi.',
        ),
        updatedAt: Value(at(-1, 17, 30)),
        createdAt: Value(at(-5, 14)),
      ),
      NotesCompanion.insert(
        id: 'n_3',
        workspaceId: ws,
        title: 'Sabah rutini üzerine',
        folder: const Value('Günlük'),
        kind: const Value('journal'),
        body: const Value(
          'Uyanır uyanmaz telefon yerine 10 dakika yürüyüş. Su, ışık, hareket.',
        ),
        updatedAt: Value(at(0, 7, 45)),
        createdAt: Value(at(0, 7, 45)),
      ),
      NotesCompanion.insert(
        id: 'n_4',
        workspaceId: ws,
        title: '2027 için 3 büyük hedef',
        folder: const Value('Hedefler'),
        kind: const Value('idea'),
        body: const Value(
          '1. Kendi işini kur\n2. Birikimi 1,5M₺ üzerine çıkar\n3. İspanyolca B1',
        ),
        updatedAt: Value(at(-2, 22)),
        createdAt: Value(at(-2, 22)),
      ),
      NotesCompanion.insert(
        id: 'n_5',
        workspaceId: ws,
        title: 'Okuma notları: Derin Çalışma',
        folder: const Value('Kitaplık'),
        kind: const Value('research'),
        body: const Value(
          'Dikkat artık kıt bir kaynak. Blok çalışma ve tek görev.',
        ),
        updatedAt: Value(at(-3, 21)),
        createdAt: Value(at(-5, 21)),
      ),
      NotesCompanion.insert(
        id: 'n_6',
        workspaceId: ws,
        title: 'Ayşe ile öğle yemeği — konuşulacaklar',
        folder: const Value('Kişiler'),
        kind: const Value('meeting'),
        body: const Value(
          'Tatil planı, doğum günü sürprizi, ev taşınma durumu.',
        ),
        updatedAt: Value(at(-1, 10)),
        createdAt: Value(at(-1, 10)),
      ),
      NotesCompanion.insert(
        id: 'n_7',
        workspaceId: ws,
        title: 'Fon sepeti karşılaştırması',
        folder: const Value('Finans'),
        kind: const Value('research'),
        body: const Value(
          'Gider oranları: %0,45 / %0,89 / %1,12. Uzun vadede fark belirgin.',
        ),
        updatedAt: Value(at(-4, 16)),
        createdAt: Value(at(-4, 16)),
      ),
      NotesCompanion.insert(
        id: 'n_8',
        workspaceId: ws,
        title: 'Hızlı fikir: haftalık gözden geçirme şablonu',
        folder: const Value('Fikirler'),
        kind: const Value('quick'),
        body: const Value('Ne iyi gitti? Ne zorladı? Gelecek hafta tek odak?'),
        updatedAt: Value(at(-5, 9)),
        createdAt: Value(at(-5, 9)),
      ),
    ]);
    batch.insertAll(db.noteLinks, [
      NoteLinksCompanion.insert(fromNoteId: 'n_1', toNoteId: 'n_7'),
      NoteLinksCompanion.insert(fromNoteId: 'n_2', toNoteId: 'n_4'),
    ]);

    // ── Finans: hesaplar ─────────────────────────────────────
    batch.insertAll(db.accounts, [
      AccountsCompanion.insert(
        id: 'a_vadesiz',
        workspaceId: ws,
        name: 'Vadesiz hesap',
        kind: const Value('checking'),
        balanceMinor: const Value(4230000),
        sortOrder: const Value(0),
      ),
      AccountsCompanion.insert(
        id: 'a_altin',
        workspaceId: ws,
        name: 'Altın (gram)',
        kind: const Value('gold'),
        balanceMinor: const Value(8690000),
        sortOrder: const Value(1),
      ),
      AccountsCompanion.insert(
        id: 'a_yatirim',
        workspaceId: ws,
        name: 'Yatırım portföyü',
        kind: const Value('investment'),
        balanceMinor: const Value(21400000),
        sortOrder: const Value(2),
      ),
      AccountsCompanion.insert(
        id: 'a_nakit',
        workspaceId: ws,
        name: 'Nakit',
        kind: const Value('cash'),
        balanceMinor: const Value(850000),
        sortOrder: const Value(3),
      ),
      AccountsCompanion.insert(
        id: 'a_ev',
        workspaceId: ws,
        name: 'Ev (tahmini değer)',
        kind: const Value('property'),
        balanceMinor: const Value(103000000),
        sortOrder: const Value(4),
      ),
    ]);

    // ── Finans: 6 aylık gelir/gider ──────────────────────────
    // Kira dışındaki kalemlerin toplamı aylık hedefe tamamlanır.
    const monthExpenses = [
      2985000,
      3040000,
      3110000,
      3020000,
      3175000,
      3175000,
    ];
    var txId = 0;
    for (var m = 5; m >= 0; m--) {
      final monthStart = DateTime(today.year, today.month - m, 1);
      final isCurrent = m == 0;
      final targetExpense = monthExpenses[5 - m];
      batch.insert(
        db.financeTransactions,
        FinanceTransactionsCompanion.insert(
          id: 'tx_${txId++}',
          workspaceId: ws,
          accountId: const Value('a_vadesiz'),
          kind: 'income',
          category: 'Maaş',
          amountMinor: 4820000,
          occurredAt: DateTime(monthStart.year, monthStart.month, 1, 9),
          note: const Value('Aylık maaş'),
        ),
      );
      final rest = targetExpense - 1800000;
      final parts = [rest * 0.28, rest * 0.14, rest * 0.18, rest * 0.40];
      final cats = ['Market', 'Ulaşım', 'Faturalar', 'Eğlence'];
      final days = [5, 8, 12, 18];
      for (var i = 0; i < 4; i++) {
        final day = isCurrent
            ? (days[i] > today.day ? today.day : days[i])
            : days[i];
        batch.insert(
          db.financeTransactions,
          FinanceTransactionsCompanion.insert(
            id: 'tx_${txId++}',
            workspaceId: ws,
            accountId: const Value('a_vadesiz'),
            kind: 'expense',
            category: cats[i],
            amountMinor: parts[i].round(),
            occurredAt: DateTime(monthStart.year, monthStart.month, day, 12),
          ),
        );
      }
      batch.insert(
        db.financeTransactions,
        FinanceTransactionsCompanion.insert(
          id: 'tx_${txId++}',
          workspaceId: ws,
          accountId: const Value('a_vadesiz'),
          kind: 'expense',
          category: 'Kira',
          amountMinor: 1800000,
          occurredAt: DateTime(monthStart.year, monthStart.month, 1, 9),
          note: const Value('Aylık kira'),
        ),
      );
    }

    // ── Birikim hedefleri ────────────────────────────────────
    batch.insertAll(db.savingsGoals, [
      SavingsGoalsCompanion.insert(
        id: 's_tatil',
        workspaceId: ws,
        name: 'Tatil birikimi',
        targetMinor: 4500000,
        currentMinor: const Value(2700000),
        dueAt: Value(at(120, 0)),
      ),
      SavingsGoalsCompanion.insert(
        id: 's_acil',
        workspaceId: ws,
        name: 'Acil durum fonu',
        targetMinor: 10000000,
        currentMinor: const Value(6000000),
        dueAt: Value(at(240, 0)),
      ),
      SavingsGoalsCompanion.insert(
        id: 's_pc',
        workspaceId: ws,
        name: 'Yeni bilgisayar',
        targetMinor: 4500000,
        currentMinor: const Value(1800000),
        dueAt: Value(at(90, 0)),
      ),
    ]);

    // ── Borçlar (ödemeleri upcoming'a düşer) ─────────────────
    int dayOfMonth(int offset) {
      final d = DateTime(today.year, today.month, today.day + offset);
      return d.day;
    }

    batch.insertAll(db.debts, [
      DebtsCompanion.insert(
        id: 'd_kart',
        workspaceId: ws,
        name: 'Kredi kartı',
        kind: const Value('credit_card'),
        remainingMinor: 640000,
        installmentMinor: const Value(640000),
        dueDay: Value(dayOfMonth(2)),
      ),
      DebtsCompanion.insert(
        id: 'd_tasit',
        workspaceId: ws,
        name: 'Taşıt taksidi',
        kind: const Value('installment'),
        remainingMinor: 9080000,
        installmentMinor: const Value(915000),
        dueDay: Value(dayOfMonth(5)),
      ),
    ]);

    // ── Etkinlik akışı (Life Timeline tohumu) ────────────────
    batch.insertAll(db.activities, [
      ActivitiesCompanion.insert(
        id: 'act_1',
        entityKind: 'task',
        entityId: 't_kira',
        action: 'completed',
        summary: 'Kira ödemesini yap tamamlandı',
        at: Value(at(0, 9, 10)),
      ),
      ActivitiesCompanion.insert(
        id: 'act_2',
        entityKind: 'task',
        entityId: 't_butce_plan',
        action: 'completed',
        summary: 'Haftalık bütçeyi gözden geçir tamamlandı',
        at: Value(at(0, 9, 40)),
      ),
      ActivitiesCompanion.insert(
        id: 'act_3',
        entityKind: 'note',
        entityId: 'n_2',
        action: 'updated',
        summary: 'Yatırımcı sunumu notu güncellendi',
        at: Value(at(-1, 17, 30)),
      ),
      ActivitiesCompanion.insert(
        id: 'act_4',
        entityKind: 'project',
        entityId: 'p_ev',
        action: 'progress',
        summary: 'Ev yenileme %64’e ulaştı',
        at: Value(at(-1, 20)),
      ),
    ]);
    batch.insertAll(db.entityLinks, [
      EntityLinksCompanion.insert(
        id: 'l_1',
        fromKind: 'task',
        fromId: 't_sunum',
        toKind: 'project',
        toId: 'p_is',
        relation: const Value('belongs_to'),
      ),
      EntityLinksCompanion.insert(
        id: 'l_2',
        fromKind: 'note',
        fromId: 'n_2',
        toKind: 'project',
        toId: 'p_is',
        relation: const Value('about'),
      ),
      EntityLinksCompanion.insert(
        id: 'l_3',
        fromKind: 'event',
        fromId: 'e_3',
        toKind: 'contact',
        toId: 'c_ayse',
        relation: const Value('with'),
      ),
      EntityLinksCompanion.insert(
        id: 'l_4',
        fromKind: 'project',
        fromId: 'p_is',
        toKind: 'goal',
        toId: 'g_is',
        relation: const Value('supports'),
      ),
      EntityLinksCompanion.insert(
        id: 'l_5',
        fromKind: 'task',
        fromId: 't_butce_plan',
        toKind: 'goal',
        toId: 'g_ev',
        relation: const Value('supports'),
      ),
    ]);

    // ── Dashboard profilleri ─────────────────────────────────
    const widgetIds = [
      'overview',
      'my_day',
      'priority_tasks',
      'life_glance',
      'habits',
      'projects',
      'upcoming',
      'briefing',
      'recent_notes',
    ];
    final profiles =
        <(String, String, String, List<String>, Map<String, String>)>[
          ('prof_daily', 'Günlük', 'home', widgetIds, {'life_glance': 'large'}),
          (
            'prof_work',
            'İş',
            'work',
            [
              'priority_tasks',
              'projects',
              'my_day',
              'overview',
              'upcoming',
              'briefing',
              'life_glance',
              'habits',
              'recent_notes',
            ],
            {'life_glance': 'wide'},
          ),
          (
            'prof_finance',
            'Finans',
            'savings',
            [
              'life_glance',
              'upcoming',
              'overview',
              'briefing',
              'priority_tasks',
              'my_day',
              'projects',
              'habits',
              'recent_notes',
            ],
            {'life_glance': 'large'},
          ),
          (
            'prof_personal',
            'Kişisel',
            'person',
            [
              'habits',
              'my_day',
              'overview',
              'projects',
              'life_glance',
              'upcoming',
              'briefing',
              'priority_tasks',
              'recent_notes',
            ],
            {'habits': 'tall', 'my_day': 'tall'},
          ),
        ];
    var pOrder = 0;
    for (final (id, name, icon, order, sizes) in profiles) {
      batch.insert(
        db.dashboardProfiles,
        DashboardProfilesCompanion.insert(
          id: id,
          name: name,
          icon: Value(icon),
          sortOrder: Value(pOrder++),
        ),
      );
      for (var i = 0; i < order.length; i++) {
        final widgetId = order[i];
        batch.insert(
          db.dashboardWidgets,
          DashboardWidgetsCompanion.insert(
            id: '${id}__$widgetId',
            profileId: id,
            widgetId: widgetId,
            position: Value(i),
            size: Value(sizes[widgetId] ?? 'wide'),
          ),
        );
      }
    }
  });

  // Demo çalışma alanı ilk tohumlamada buranın sonuna kadar tek batch'te yazılır.
}

/// Demo verisini temizler ve boş bir kişisel çalışma alanı bırakır.
Future<void> clearDemoData(AppDatabase db) async {
  await db.batch((batch) {
    batch.deleteWhere(db.dashboardWidgets, (_) => const Constant(true));
    batch.deleteWhere(db.dashboardProfiles, (_) => const Constant(true));
    batch.deleteWhere(db.activities, (_) => const Constant(true));
    batch.deleteWhere(db.entityLinks, (_) => const Constant(true));
    batch.deleteWhere(db.noteLinks, (_) => const Constant(true));
    batch.deleteWhere(db.notes, (_) => const Constant(true));
    batch.deleteWhere(db.habitLogs, (_) => const Constant(true));
    batch.deleteWhere(db.habits, (_) => const Constant(true));
    batch.deleteWhere(db.calendarEvents, (_) => const Constant(true));
    batch.deleteWhere(db.tasks, (_) => const Constant(true));
    batch.deleteWhere(db.financeTransactions, (_) => const Constant(true));
    batch.deleteWhere(db.accounts, (_) => const Constant(true));
    batch.deleteWhere(db.savingsGoals, (_) => const Constant(true));
    batch.deleteWhere(db.debts, (_) => const Constant(true));
    batch.deleteWhere(db.milestones, (_) => const Constant(true));
    batch.deleteWhere(db.projects, (_) => const Constant(true));
    batch.deleteWhere(db.goals, (_) => const Constant(true));
    batch.deleteWhere(db.contacts, (_) => const Constant(true));
    batch.deleteWhere(db.workspaces, (_) => const Constant(true));
    batch.deleteWhere(db.appSettings, (_) => const Constant(true));
    batch.insert(
      db.workspaces,
      WorkspacesCompanion.insert(
        id: 'ws_main',
        name: 'Kişisel',
        isDemo: const Value(false),
      ),
    );
    batch.insert(
      db.appSettings,
      const AppSettingsCompanion(key: Value('userName'), value: Value('Ben')),
    );
    batch.insert(
      db.appSettings,
      const AppSettingsCompanion(
        key: Value('activeWorkspaceId'),
        value: Value('ws_main'),
      ),
    );
    batch.insert(
      db.appSettings,
      const AppSettingsCompanion(
        key: Value('activeProfileId'),
        value: Value('prof_daily'),
      ),
    );
    batch.insert(
      db.appSettings,
      const AppSettingsCompanion(
        key: Value('themeMode'),
        value: Value('system'),
      ),
    );
    batch.insert(
      db.dashboardProfiles,
      DashboardProfilesCompanion.insert(
        id: 'prof_daily',
        name: 'Günlük',
        icon: const Value('home'),
        sortOrder: const Value(0),
      ),
    );
    const order = [
      'overview',
      'my_day',
      'priority_tasks',
      'life_glance',
      'habits',
      'projects',
      'upcoming',
      'briefing',
      'recent_notes',
    ];
    for (var i = 0; i < order.length; i++) {
      batch.insert(
        db.dashboardWidgets,
        DashboardWidgetsCompanion.insert(
          id: 'prof_daily__${order[i]}',
          profileId: 'prof_daily',
          widgetId: order[i],
          position: Value(i),
        ),
      );
    }
  });
}

/// Boş alandan örnek demo çalışma alanına geri döner.
Future<void> reloadDemoData(AppDatabase db) async {
  await db.batch((batch) {
    batch.deleteWhere(db.dashboardWidgets, (_) => const Constant(true));
    batch.deleteWhere(db.dashboardProfiles, (_) => const Constant(true));
    batch.deleteWhere(db.activities, (_) => const Constant(true));
    batch.deleteWhere(db.entityLinks, (_) => const Constant(true));
    batch.deleteWhere(db.noteLinks, (_) => const Constant(true));
    batch.deleteWhere(db.notes, (_) => const Constant(true));
    batch.deleteWhere(db.habitLogs, (_) => const Constant(true));
    batch.deleteWhere(db.habits, (_) => const Constant(true));
    batch.deleteWhere(db.calendarEvents, (_) => const Constant(true));
    batch.deleteWhere(db.tasks, (_) => const Constant(true));
    batch.deleteWhere(db.financeTransactions, (_) => const Constant(true));
    batch.deleteWhere(db.accounts, (_) => const Constant(true));
    batch.deleteWhere(db.savingsGoals, (_) => const Constant(true));
    batch.deleteWhere(db.debts, (_) => const Constant(true));
    batch.deleteWhere(db.milestones, (_) => const Constant(true));
    batch.deleteWhere(db.projects, (_) => const Constant(true));
    batch.deleteWhere(db.goals, (_) => const Constant(true));
    batch.deleteWhere(db.contacts, (_) => const Constant(true));
    batch.deleteWhere(db.workspaces, (_) => const Constant(true));
    batch.deleteWhere(db.appSettings, (_) => const Constant(true));
  });
  await seedDemoIfEmpty(db);
}
