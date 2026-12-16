import '../../../../core/l10n/app_strings.dart';

/// Kind of work a sales task represents, shown as "Tipe" on the task form.
enum OpportunityTaskType { phone, meeting, task }

extension OpportunityTaskTypeX on OpportunityTaskType {
  String get label => switch (this) {
    OpportunityTaskType.phone => AppStrings.opportunityTaskTypePhone,
    OpportunityTaskType.meeting => AppStrings.opportunityTaskTypeMeeting,
    OpportunityTaskType.task => AppStrings.opportunityTaskTypeTask,
  };
}

/// Lifecycle of a sales task.
enum OpportunityTaskStatus { planned, inProgress, completed }

extension OpportunityTaskStatusX on OpportunityTaskStatus {
  String get label => switch (this) {
    OpportunityTaskStatus.planned => AppStrings.opportunityTaskStatusPlanned,
    OpportunityTaskStatus.inProgress =>
      AppStrings.opportunityTaskStatusInProgress,
    OpportunityTaskStatus.completed =>
      AppStrings.opportunityTaskStatusCompleted,
  };
}

/// One task linked to a sales opportunity.
///
/// Mirrors the "Tambah Task" form: the task carries its own document number,
/// type, schedule, assignee and PIC, and appears on the opportunity detail
/// under "Riwayat Task".
class OpportunityTask {
  const OpportunityTask({
    required this.id,
    required this.documentNumber,
    required this.organization,
    required this.title,
    required this.type,
    required this.status,
    required this.startDate,
    required this.dueDate,
    required this.startTime,
    required this.reminder,
    required this.duration,
    required this.assignee,
    required this.pic,
    required this.opportunityId,
    required this.description,
    required this.createdAt,
  });

  final String id;
  final String documentNumber;
  final String organization;
  final String title;
  final OpportunityTaskType type;
  final OpportunityTaskStatus status;

  /// First day of work, rendered as `Tanggal mulai`.
  final DateTime startDate;

  /// Deadline, rendered as `Tanggal selesai` / `Target selesai`.
  final DateTime dueDate;

  /// Start hour as `HH:mm`; the UI appends ` WIB`.
  final String startTime;

  /// Free-text reminder lead, e.g. `15 menit`.
  final String reminder;

  /// Free-text estimate, e.g. `30 menit`.
  final String duration;

  /// `Pengguna` on the form.
  final String assignee;

  /// Person in charge, shown next to [assignee].
  final String pic;

  /// Opportunity the task is filed under, e.g. `plg-0011`.
  final String opportunityId;

  final String description;
  final DateTime createdAt;

  bool get isCompleted => status == OpportunityTaskStatus.completed;

  OpportunityTask copyWith({
    String? documentNumber,
    String? organization,
    String? title,
    OpportunityTaskType? type,
    OpportunityTaskStatus? status,
    DateTime? startDate,
    DateTime? dueDate,
    String? startTime,
    String? reminder,
    String? duration,
    String? assignee,
    String? pic,
    String? opportunityId,
    String? description,
  }) {
    return OpportunityTask(
      id: id,
      documentNumber: documentNumber ?? this.documentNumber,
      organization: organization ?? this.organization,
      title: title ?? this.title,
      type: type ?? this.type,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      dueDate: dueDate ?? this.dueDate,
      startTime: startTime ?? this.startTime,
      reminder: reminder ?? this.reminder,
      duration: duration ?? this.duration,
      assignee: assignee ?? this.assignee,
      pic: pic ?? this.pic,
      opportunityId: opportunityId ?? this.opportunityId,
      description: description ?? this.description,
      createdAt: createdAt,
    );
  }
}
