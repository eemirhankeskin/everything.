/// Ekranların tükettiği sade görünüm modelleri.
/// Drift satırları burada UI dostu tiplere dönüşür.
library;

import 'package:material_ui/material_ui.dart' show IconData;

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.priority,
    this.notes = '',
    this.dueAt,
    this.startAt,
    this.doneAt,
    this.done = false,
    this.projectId,
    this.projectName,
    this.estimateMin,
    this.goalTitle,
  });

  final String id;
  final String title;
  final int priority; // 0 düşük · 1 orta · 2 yüksek
  final String notes;
  final DateTime? dueAt;
  final DateTime? startAt;
  final DateTime? doneAt;
  final bool done;
  final String? projectId;
  final String? projectName;
  final int? estimateMin;
  final String? goalTitle;
}

class EventItem {
  const EventItem({
    required this.id,
    required this.title,
    required this.kind,
    required this.startAt,
    required this.endAt,
    this.location,
    this.notes = '',
    this.projectName,
  });

  final String id;
  final String title;
  final String kind; // work · person · health · finance · project · other
  final DateTime startAt;
  final DateTime endAt;
  final String? location;
  final String notes;
  final String? projectName;

  Duration get duration => endAt.difference(startAt);
}

class HabitItem {
  const HabitItem({
    required this.id,
    required this.name,
    required this.icon,
    required this.doneToday,
    required this.last7,
    required this.streak,
    required this.targetPerWeek,
  });

  final String id;
  final String name;
  final String icon;
  final bool doneToday;
  final List<bool> last7; // en eski → bugün
  final int streak;
  final int targetPerWeek;
}

class AccountItem {
  const AccountItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.balanceMinor,
  });

  final String id;
  final String name;
  final String kind;
  final int balanceMinor;
}

class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.kind,
    required this.category,
    required this.amountMinor,
    required this.occurredAt,
    this.note = '',
    this.accountId,
    this.accountName,
  });

  final String id;
  final String kind; // income · expense
  final String category;
  final int amountMinor;
  final DateTime occurredAt;
  final String note;
  final String? accountId;
  final String? accountName;

  bool get isIncome => kind == 'income';
}

class DebtItem {
  const DebtItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.remainingMinor,
    required this.installmentMinor,
    required this.dueDay,
  });

  final String id;
  final String name;
  final String kind; // credit_card · loan · installment · personal
  final int remainingMinor;
  final int installmentMinor;
  final int dueDay;
}

class PaymentItem {
  const PaymentItem({
    required this.id,
    required this.title,
    required this.dueAt,
    required this.amountMinor,
    required this.kind,
  });

  final String id;
  final String title;
  final DateTime dueAt;
  final int amountMinor;
  final String kind;
}

class SavingsGoalItem {
  const SavingsGoalItem({
    required this.id,
    required this.name,
    required this.targetMinor,
    required this.currentMinor,
    this.dueAt,
  });

  final String id;
  final String name;
  final int targetMinor;
  final int currentMinor;
  final DateTime? dueAt;

  double get ratio =>
      targetMinor == 0 ? 0 : (currentMinor / targetMinor).clamp(0, 1);
}

class MilestoneItem {
  const MilestoneItem({
    required this.id,
    required this.projectId,
    required this.title,
    this.dueAt,
    this.done = false,
    this.sortOrder = 0,
  });

  final String id;
  final String projectId;
  final String title;
  final DateTime? dueAt;
  final bool done;
  final int sortOrder;
}

class ProjectItem {
  const ProjectItem({
    required this.id,
    required this.name,
    required this.progress,
    this.nextMilestone,
    this.nextMilestoneAt,
    this.dueAt,
    this.description = '',
    this.status = 'active',
    this.openTasks = 0,
    this.doneTasks = 0,
    this.milestones = const [],
  });

  final String id;
  final String name;
  final int progress;
  final String? nextMilestone;
  final DateTime? nextMilestoneAt;
  final DateTime? dueAt;
  final String description;
  final String status;
  final int openTasks;
  final int doneTasks;
  final List<MilestoneItem> milestones;
}

class GoalItem {
  const GoalItem({
    required this.id,
    required this.title,
    required this.horizon,
    required this.category,
    required this.progress,
    this.targetDate,
  });

  final String id;
  final String title;
  final String horizon;
  final String category;
  final int progress;
  final DateTime? targetDate;
}

class UpcomingItem {
  const UpcomingItem({
    required this.title,
    required this.kind,
    required this.at,
    this.amountMinor,
  });

  final String title;
  final String kind; // payment · birthday · event · deadline
  final DateTime at;
  final int? amountMinor;
}

class NoteItem {
  const NoteItem({
    required this.id,
    required this.title,
    required this.folder,
    required this.kind,
    required this.updatedAt,
    this.body = '',
    this.pinned = false,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String folder;
  final String kind;
  final bool pinned;
  final DateTime updatedAt;
  final DateTime? createdAt;
}

class MonthBar {
  const MonthBar({
    required this.month,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final DateTime month;
  final int incomeMinor;
  final int expenseMinor;
}

class FinanceOverview {
  const FinanceOverview({
    required this.incomeMinor,
    required this.expenseMinor,
    required this.netWorthMinor,
    required this.debtMinor,
    required this.assetMinor,
    required this.accounts,
    required this.upcomingPayments,
    required this.savingsGoals,
    required this.monthly,
    this.transactions = const [],
    this.debts = const [],
  });

  final int incomeMinor;
  final int expenseMinor;
  final int netWorthMinor;
  final int debtMinor;
  final int assetMinor;
  final List<AccountItem> accounts;
  final List<PaymentItem> upcomingPayments;
  final List<SavingsGoalItem> savingsGoals;
  final List<MonthBar> monthly;
  final List<TransactionItem> transactions;
  final List<DebtItem> debts;

  int get savingsMinor => incomeMinor - expenseMinor;
}

class ModuleCounter {
  const ModuleCounter({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.route,
    required this.icon,
    this.available = true,
    this.tall = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final String route;
  final IconData icon;
  final bool available;
  final bool tall;
}
