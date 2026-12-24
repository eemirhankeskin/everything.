import 'package:drift/native.dart';
import 'package:everything/data/db.dart';
import 'package:everything/data/repo.dart';
import 'package:everything/data/seed.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late Repo repo;

  Future<Repo> fresh() async {
    await seedDemoIfEmpty(db);
    final r = Repo(db);
    await r.clearDemo();
    r.clearUndo();
    return r;
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = Repo(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('görevler', () {
    test('ekle, güncelle, tamamla, sil ve geri al', () async {
      await seedDemoIfEmpty(db);
      final due = DateTime(2026, 12, 25, 18);
      await repo.addTask(
        title: 'Rapor yaz',
        notes: 'ilk taslak',
        priority: 2,
        dueAt: due,
        estimateMin: 45,
      );

      var home = await repo.loadHome();
      final t = home.tasks.firstWhere((x) => x.title == 'Rapor yaz');
      expect(t.priority, 2);
      expect(t.notes, 'ilk taslak');
      expect(t.estimateMin, 45);
      expect(t.done, isFalse);
      expect(t.dueAt, due);

      await repo.updateTask(
        t.id,
        title: 'Raporu bitir',
        notes: 'son hâl',
        priority: 1,
        dueAt: due,
        estimateMin: 60,
      );
      home = await repo.loadHome();
      final updated = home.tasks.firstWhere((x) => x.id == t.id);
      expect(updated.title, 'Raporu bitir');
      expect(updated.priority, 1);
      expect(updated.notes, 'son hâl');
      expect(updated.estimateMin, 60);

      await repo.toggleTask(t.id, true);
      home = await repo.loadHome();
      final doneTask = home.tasks.firstWhere((x) => x.id == t.id);
      expect(doneTask.done, isTrue);
      expect(doneTask.doneAt, isNotNull);

      await repo.toggleTask(t.id, false);
      expect(
        (await repo.loadHome()).tasks.firstWhere((x) => x.id == t.id).done,
        isFalse,
      );

      await repo.deleteTask(t.id);
      expect((await repo.loadHome()).tasks.any((x) => x.id == t.id), isFalse);

      expect(
        await repo.undoLast(expectedLabel: 'Görev silindi'),
        'Görev silindi',
      );
      expect((await repo.loadHome()).tasks.any((x) => x.id == t.id), isTrue);
    });

    test('yanlış etiketle geri alma çalışmaz', () async {
      await seedDemoIfEmpty(db);
      await repo.addTask(title: 'A');
      await repo.addTask(title: 'B');
      expect(await repo.undoLast(expectedLabel: 'Görev silindi'), isNull);
      expect(repo.lastUndoLabel, 'Görev eklendi');
      expect(
        await repo.undoLast(expectedLabel: 'Görev eklendi'),
        'Görev eklendi',
      );
      expect(repo.canUndo, isTrue);
    });

    test('taşınan görevler bugüne alınır', () async {
      final r = await fresh();
      final now = DateTime(2026, 12, 20, 10);
      final yesterday = DateTime(2026, 12, 19, 18);
      final today = DateTime(2026, 12, 20, 18);
      await r.addTask(title: 'Dünden', dueAt: yesterday);
      await r.addTask(title: 'Bugünden', dueAt: today);
      await r.addTask(title: 'Tarihsiz');

      final moved = await r.carryOverToToday(now);
      expect(moved, 1);
      final home = await r.loadHome(clock: now);
      final carried = home.tasks.firstWhere((t) => t.title == 'Dünden');
      expect(carried.dueAt!.day, 20);
      expect(home.tasks.firstWhere((t) => t.title == 'Tarihsiz').dueAt, isNull);

      final undone = await r.undoLast(expectedLabel: 'Görevler bugüne alındı');
      expect(undone, 'Görevler bugüne alındı');
      final before = await r.loadHome(clock: now);
      expect(
        before.tasks.firstWhere((t) => t.title == 'Dünden').dueAt!.day,
        19,
      );
    });
  });

  group('etkinlikler', () {
    test('ekle, güncelle, sil ve geri al', () async {
      final r = await fresh();
      final start = DateTime(2026, 12, 21, 10);
      await r.addEvent(
        title: 'Toplantı',
        startAt: start,
        endAt: start.add(const Duration(minutes: 45)),
        kind: 'work',
        location: 'Ofis',
      );
      var home = await r.loadHome(clock: start);
      final e = home.events.single;
      expect(e.title, 'Toplantı');
      expect(e.duration.inMinutes, 45);
      expect(e.location, 'Ofis');

      await r.updateEvent(
        e.id,
        title: 'Haftalık toplantı',
        startAt: start.add(const Duration(hours: 1)),
        endAt: start.add(const Duration(hours: 2)),
        kind: 'project',
        location: 'Online',
        notes: 'gündem',
      );
      home = await r.loadHome(clock: start);
      final u = home.events.single;
      expect(u.title, 'Haftalık toplantı');
      expect(u.kind, 'project');
      expect(u.location, 'Online');
      expect(u.notes, 'gündem');
      expect(u.startAt.hour, 11);

      await r.deleteEvent(e.id);
      expect((await r.loadHome(clock: start)).events, isEmpty);
      await r.undoLast(expectedLabel: 'Etkinlik silindi');
      expect(
        (await r.loadHome(clock: start)).events.single.title,
        'Haftalık toplantı',
      );
    });
  });

  group('alışkanlıklar', () {
    test('ekle, işaretle, güncelle, sil ve geri al', () async {
      final r = await fresh();
      final now = DateTime(2026, 12, 20, 9);
      await r.addHabit('Su iç', targetPerWeek: 7);
      var home = await r.loadHome(clock: now);
      final h = home.habits.single;
      expect(h.doneToday, isFalse);
      expect(h.targetPerWeek, 7);

      await r.toggleHabit(h.id, now);
      home = await r.loadHome(clock: now);
      expect(home.habits.single.doneToday, isTrue);
      expect(home.habits.single.streak, 1);

      await r.toggleHabit(h.id, now);
      expect((await r.loadHome(clock: now)).habits.single.doneToday, isFalse);

      await r.updateHabit(h.id, name: 'Günde 2L su', targetPerWeek: 5);
      home = await r.loadHome(clock: now);
      expect(home.habits.single.name, 'Günde 2L su');
      expect(home.habits.single.targetPerWeek, 5);

      await r.deleteHabit(h.id);
      expect((await r.loadHome(clock: now)).habits, isEmpty);
      await r.undoLast(expectedLabel: 'Alışkanlık silindi');
      expect((await r.loadHome(clock: now)).habits.single.name, 'Günde 2L su');
    });
  });

  group('notlar', () {
    test('ekle, sabitle, güncelle, sil ve geri al', () async {
      final r = await fresh();
      await r.addNote(
        title: 'Fikir',
        body: 'Uygulama fikri',
        folder: 'Fikirler',
      );
      await r.addNote(
        title: 'Sabit not',
        body: 'Önemli',
        folder: 'İş',
        pinned: true,
      );
      var home = await r.loadHome();
      expect(home.notes, hasLength(2));
      // Sabitlenen not listenin başında gelir.
      expect(home.notes.first.title, 'Sabit not');
      expect(home.notes.first.pinned, isTrue);
      expect(home.notes.first.body, 'Önemli');
      expect(home.notes.first.createdAt, isNotNull);

      final n = home.notes.firstWhere((x) => x.title == 'Fikir');
      await r.updateNote(
        n.id,
        title: 'Yeni fikir',
        body: 'Güncel içerik',
        folder: 'Araştırma',
        kind: 'research',
        pinned: true,
      );
      home = await r.loadHome();
      final u = home.notes.firstWhere((x) => x.id == n.id);
      expect(u.title, 'Yeni fikir');
      expect(u.body, 'Güncel içerik');
      expect(u.folder, 'Araştırma');
      expect(u.kind, 'research');
      expect(u.pinned, isTrue);
      expect(home.notes.first.id, n.id);

      await r.deleteNote(n.id);
      home = await r.loadHome();
      expect(home.notes.any((x) => x.id == n.id), isFalse);
      await r.undoLast(expectedLabel: 'Not silindi');
      expect((await r.loadHome()).notes.any((x) => x.id == n.id), isTrue);
    });
  });

  group('finans', () {
    test(
      'işlem ekleme bakiyeyi günceller; güncelleme ve silme düzeltir',
      () async {
        final r = await fresh();
        await r.addAccount(
          name: 'Vadesiz',
          kind: 'checking',
          balanceMinor: 100000,
        );
        var acct = (await r.loadHome()).finance.accounts.single;
        expect(acct.balanceMinor, 100000);

        await r.addTransaction(
          kind: 'expense',
          category: 'Market',
          amountMinor: 25000,
          accountId: acct.id,
          note: 'haftalık alışveriş',
        );
        var f = (await r.loadHome()).finance;
        expect(f.accounts.single.balanceMinor, 75000);
        expect(f.transactions.single.amountMinor, 25000);
        expect(f.transactions.single.accountName, 'Vadesiz');
        expect(f.expenseMinor, 25000);

        // Gideri gelire çevir: eski etki geri alınır, yeni etki eklenir.
        final tx = f.transactions.single;
        await r.updateTransaction(
          tx.id,
          kind: 'income',
          category: 'Maaş',
          amountMinor: 50000,
          accountId: acct.id,
          note: 'ek gelir',
        );
        f = (await r.loadHome()).finance;
        expect(f.accounts.single.balanceMinor, 150000);
        final updated = f.transactions.single;
        expect(updated.kind, 'income');
        expect(updated.amountMinor, 50000);
        expect(updated.category, 'Maaş');

        await r.deleteTransaction(tx.id);
        f = (await r.loadHome()).finance;
        expect(f.accounts.single.balanceMinor, 100000);
        expect(f.transactions, isEmpty);

        await r.undoLast(expectedLabel: 'İşlem silindi');
        f = (await r.loadHome()).finance;
        expect(f.transactions, hasLength(1));
        expect(f.accounts.single.balanceMinor, 150000);
      },
    );

    test('işlem hesaplar arasında taşınınca bakiyeler düzelir', () async {
      final r = await fresh();
      await r.addAccount(name: 'Nakit', kind: 'cash', balanceMinor: 40000);
      await r.addAccount(name: 'Banka', kind: 'checking', balanceMinor: 20000);
      var accounts = (await r.loadHome()).finance.accounts;
      final cash = accounts.firstWhere((a) => a.name == 'Nakit');
      final bank = accounts.firstWhere((a) => a.name == 'Banka');

      await r.addTransaction(
        kind: 'expense',
        category: 'Yemek',
        amountMinor: 5000,
        accountId: cash.id,
      );
      await r.addTransaction(
        kind: 'income',
        category: 'Ek gelir',
        amountMinor: 10000,
        accountId: bank.id,
      );
      var f = (await r.loadHome()).finance;
      expect(f.accounts.firstWhere((a) => a.id == cash.id).balanceMinor, 35000);
      expect(f.accounts.firstWhere((a) => a.id == bank.id).balanceMinor, 30000);

      // Nakit gideri banka hesabına taşı ve tutarı artır.
      final exp = f.transactions.firstWhere((t) => t.kind == 'expense');
      await r.updateTransaction(
        exp.id,
        kind: 'expense',
        category: 'Yemek',
        amountMinor: 8000,
        accountId: bank.id,
      );
      f = (await r.loadHome()).finance;
      expect(f.accounts.firstWhere((a) => a.id == cash.id).balanceMinor, 40000);
      expect(f.accounts.firstWhere((a) => a.id == bank.id).balanceMinor, 22000);
    });

    test('boş çalışma alanında işlem "Vadesiz hesap" açar', () async {
      final r = await fresh();
      await r.addTransaction(
        kind: 'expense',
        category: 'Ulaşım',
        amountMinor: 3000,
      );
      final f = (await r.loadHome()).finance;
      expect(f.accounts.single.name, 'Vadesiz hesap');
      expect(f.accounts.single.balanceMinor, -3000);
      expect(f.transactions.single.accountId, f.accounts.single.id);
    });

    test('hesap güncelleme ve silme işlemleri korur', () async {
      final r = await fresh();
      await r.addAccount(name: 'Eski ad', kind: 'cash', balanceMinor: 10000);
      final a = (await r.loadHome()).finance.accounts.single;
      await r.addTransaction(
        kind: 'expense',
        category: 'Market',
        amountMinor: 2000,
        accountId: a.id,
      );

      await r.updateAccount(
        a.id,
        name: 'Yeni ad',
        kind: 'savings',
        balanceMinor: 123456,
      );
      var updated = (await r.loadHome()).finance.accounts.single;
      expect(updated.name, 'Yeni ad');
      expect(updated.kind, 'savings');
      expect(updated.balanceMinor, 123456);

      await r.deleteAccount(a.id);
      final f = (await r.loadHome()).finance;
      expect(f.accounts, isEmpty);
      expect(f.transactions, hasLength(1));
      expect(f.transactions.single.accountId, isNull);

      await r.undoLast(expectedLabel: 'Hesap silindi');
      final back = (await r.loadHome()).finance;
      expect(back.accounts.single.name, 'Yeni ad');
      expect(back.transactions.single.accountId, a.id);
    });

    test('birikim hedefi ekle, güncelle, sil', () async {
      final r = await fresh();
      final due = DateTime(2027, 6, 1);
      await r.addSavingsGoal(
        name: 'Tatil',
        targetMinor: 4500000,
        currentMinor: 1000000,
        dueAt: due,
      );
      var g = (await r.loadHome()).finance.savingsGoals.single;
      expect(g.name, 'Tatil');
      expect(g.targetMinor, 4500000);
      expect(g.currentMinor, 1000000);
      expect(g.dueAt, due);
      expect(g.ratio, closeTo(1000000 / 4500000, 0.001));

      await r.updateSavingsGoal(
        g.id,
        name: 'Tatil fonu',
        targetMinor: 5000000,
        currentMinor: 2500000,
      );
      g = (await r.loadHome()).finance.savingsGoals.single;
      expect(g.name, 'Tatil fonu');
      expect(g.currentMinor, 2500000);
      expect(g.dueAt, isNull);

      await r.deleteSavingsGoal(g.id);
      expect((await r.loadHome()).finance.savingsGoals, isEmpty);
      await r.undoLast(expectedLabel: 'Birikim hedefi silindi');
      expect(
        (await r.loadHome()).finance.savingsGoals.single.name,
        'Tatil fonu',
      );
    });

    test('borç ekle, güncelle, sil; yaklaşan ödemelere yansır', () async {
      final r = await fresh();
      final now = DateTime(2026, 12, 20, 10);
      await r.addDebt(
        name: 'Kredi kartı',
        kind: 'credit_card',
        remainingMinor: 640000,
        installmentMinor: 160000,
        dueDay: 25,
      );
      var f = (await r.loadHome(clock: now)).finance;
      expect(f.debts.single.name, 'Kredi kartı');
      expect(f.debtMinor, 640000);
      expect(f.upcomingPayments, isNotEmpty);
      expect(f.upcomingPayments.first.amountMinor, 160000);
      final d = f.debts.single;

      await r.updateDebt(
        d.id,
        name: 'Kredi kartı (yeni)',
        kind: 'loan',
        remainingMinor: 480000,
        installmentMinor: 120000,
        dueDay: 5,
      );
      f = (await r.loadHome(clock: now)).finance;
      expect(f.debts.single.name, 'Kredi kartı (yeni)');
      expect(f.debts.single.kind, 'loan');
      expect(f.debts.single.dueDay, 5);
      expect(f.debtMinor, 480000);

      await r.deleteDebt(d.id);
      f = (await r.loadHome(clock: now)).finance;
      expect(f.debts, isEmpty);
      expect(f.debtMinor, 0);
    });
  });

  group('projeler ve hedefler', () {
    test('proje ekle, ilerleme, kilometre taşı, sil ve geri al', () async {
      final r = await fresh();
      await r.addProject(name: 'Ev yenileme', description: 'Mutfak ve banyo');
      var home = await r.loadHome();
      final pr = home.projects.single;
      expect(pr.name, 'Ev yenileme');
      expect(pr.description, 'Mutfak ve banyo');
      expect(pr.progress, 0);
      expect(pr.openTasks, 0);

      await r.addTask(title: 'Fayans seç', projectId: pr.id);
      await r.addTask(title: 'Boya rengi seç', projectId: pr.id);
      home = await r.loadHome();
      expect(home.projects.single.openTasks, 2);
      final task = home.tasks.firstWhere((t) => t.title == 'Fayans seç');
      expect(task.projectName, 'Ev yenileme');
      await r.toggleTask(task.id, true);
      expect((await r.loadHome()).projects.single.doneTasks, 1);
      expect((await r.loadHome()).projects.single.openTasks, 1);

      await r.addMilestone(
        pr.id,
        title: 'Mutfak dolabı',
        dueAt: DateTime(2026, 12, 28),
      );
      home = await r.loadHome();
      var project = home.projects.single;
      expect(project.milestones, hasLength(1));
      expect(project.nextMilestone, 'Mutfak dolabı');
      final m = project.milestones.single;

      await r.toggleMilestone(m.id, true);
      project = (await r.loadHome()).projects.single;
      expect(project.milestones.single.done, isTrue);
      expect(project.nextMilestone, isNull);

      await r.updateMilestone(
        m.id,
        title: 'Mutfak dolabı montajı',
        dueAt: null,
      );
      project = (await r.loadHome()).projects.single;
      expect(project.milestones.single.title, 'Mutfak dolabı montajı');
      expect(project.milestones.single.dueAt, isNull);

      await r.setProjectProgress(pr.id, 65);
      expect((await r.loadHome()).projects.single.progress, 65);
      await r.setProjectProgress(pr.id, 160);
      expect((await r.loadHome()).projects.single.progress, 100);

      await r.updateProject(
        pr.id,
        name: 'Ev yenileme 2',
        description: 'Güncel',
      );
      project = (await r.loadHome()).projects.single;
      expect(project.name, 'Ev yenileme 2');
      expect(project.description, 'Güncel');

      await r.deleteMilestone(m.id);
      expect((await r.loadHome()).projects.single.milestones, isEmpty);
      await r.undoLast(expectedLabel: 'Kilometre taşı silindi');
      expect((await r.loadHome()).projects.single.milestones, hasLength(1));

      await r.deleteProject(pr.id);
      home = await r.loadHome();
      expect(home.projects, isEmpty);
      // Görevler silinmez; yalnızca proje bağlantısı kopar.
      expect(
        home.tasks.where(
          (t) => t.title == 'Fayans seç' || t.title == 'Boya rengi seç',
        ),
        hasLength(2),
      );
      expect(
        home.tasks.where((t) => t.title == 'Fayans seç').single.projectId,
        isNull,
      );

      await r.undoLast(expectedLabel: 'Proje silindi');
      home = await r.loadHome();
      expect(home.projects.single.milestones, hasLength(1));
      expect(
        home.tasks.firstWhere((t) => t.title == 'Fayans seç').projectId,
        pr.id,
      );
    });

    test('hedef ekle, güncelle, sil ve geri al', () async {
      final r = await fresh();
      final target = DateTime(2027, 3, 1);
      await r.addGoal(
        'Bu yıl 24 kitap oku',
        horizon: 'yearly',
        category: 'learning',
        progress: 25,
        targetDate: target,
      );
      var g = (await r.loadHome()).goals.single;
      expect(g.title, 'Bu yıl 24 kitap oku');
      expect(g.horizon, 'yearly');
      expect(g.category, 'learning');
      expect(g.progress, 25);
      expect(g.targetDate, target);

      await r.updateGoal(
        g.id,
        title: 'Bu yıl 30 kitap oku',
        horizon: 'five_year',
        category: 'personal',
        progress: 140,
        targetDate: null,
      );
      g = (await r.loadHome()).goals.single;
      expect(g.title, 'Bu yıl 30 kitap oku');
      expect(g.horizon, 'five_year');
      expect(g.category, 'personal');
      expect(g.progress, 100);
      expect(g.targetDate, isNull);

      await r.deleteGoal(g.id);
      expect((await r.loadHome()).goals, isEmpty);
      await r.undoLast(expectedLabel: 'Hedef silindi');
      expect((await r.loadHome()).goals.single.title, 'Bu yıl 30 kitap oku');
    });
  });

  group('ayarlar ve geri alma yığını', () {
    test('ayar okuma/yazma', () async {
      await seedDemoIfEmpty(db);
      expect(await repo.getSetting('userName'), 'Ben');
      await repo.setSetting('userName', 'Emirhan');
      expect(await repo.getSetting('userName'), 'Emirhan');
      expect((await repo.loadHome()).userName, 'Emirhan');
    });

    test(
      'geri alma yığını en fazla 25 adım tutar ve boşalınca null döner',
      () async {
        final r = await fresh();
        for (var i = 0; i < 30; i++) {
          await r.addNote(title: 'Not $i');
        }
        var undos = 0;
        while (await r.undoLast() != null) {
          undos++;
        }
        expect(undos, 25);
        expect(r.canUndo, isFalse);
        // En eski 5 not geri alınamadığı için geriye 5 not kalır.
        expect((await r.loadHome()).notes, hasLength(5));
      },
    );
  });
}
