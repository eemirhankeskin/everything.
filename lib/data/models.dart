/// Ekranların tükettiği sade görünüm modelleri.
/// Drift satırları burada UI dostu tiplere dönüşür.
library;

import 'package:flutter/material.dart' show IconData;

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.priority,
    this.dueAt,
    this.startAt,
    this.doneAt,
    this.done = false,
    this.projectName,
    this.estimateMin,
    this.goalTitle,
  });

  final String id;
  final String title;
  final int priority; // 0 düşük · 1 orta · 2 yüksek
  final DateTime? dueAt;
  final DateTime? startAt;
  final DateTime? doneAt;
  final bool done;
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
    this.projectName,
  });

  final String id;
  final String title;
  final String kind; // work · person · health · finance · project · other
  final DateTime startAt;
  final DateTime endAt;
  final String? location;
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

class PaymentItem {
  const PaymentItem({
    required this.title,
    required this.dueAt,
    required this.amountMinor,
    required this.kind,
  });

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

  double get ratio => targetMinor == 0 ? 0 : (currentMinor / targetMinor).clamp(0, 1);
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
    this.openTasks = 0,
    this.doneTasks = 0,
  });

  final String id;
  final String name;
  final int progress;
  final String? nextMilestone;
  final DateTime? nextMilestoneAt;
  final DateTime? dueAt;
  final String description;
  final int openTasks;
  final int doneTasks;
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
  });

  final String id;
  final String title;
  final String folder;
  final String kind;
  final DateTime updatedAt;
}

class MonthBar {
  const MonthBar({required this.month, required this.incomeMinor, required this.expenseMinor});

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
