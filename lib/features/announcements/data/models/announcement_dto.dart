import '../../../../core/network/api_date.dart';
import '../../domain/entities/announcement.dart';

String? _string(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

bool _bool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    return normalized == 'true' || normalized == 'y' || normalized == 'yes';
  }
  return false;
}

/// One row of `/api/announcements` and `/api/announcements/{id}`.
class AnnouncementDto {
  const AnnouncementDto({
    required this.id,
    required this.title,
    required this.description,
    this.categoryTitle = '',
    this.organizationName = '',
    this.active = false,
    this.startDate,
    this.endDate,
    this.createdAt,
    this.createdBy = '',
  });

  final String id;
  final String title;
  final String description;
  final String categoryTitle;
  final String organizationName;
  final bool active;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? createdAt;
  final String createdBy;

  factory AnnouncementDto.fromJson(Map<String, dynamic> json) {
    return AnnouncementDto(
      id: _string(json['id']) ?? '',
      title: _string(json['title']) ?? '',
      description: _string(json['description']) ?? '',
      categoryTitle: _string(json['categoryTitle']) ?? '',
      organizationName: _string(json['organizationName']) ?? '',
      active: _bool(json['active']),
      startDate: parseApiDate(json['startDate']),
      endDate: parseApiDate(json['endDate']),
      createdAt: parseApiDate(json['createdAt']),
      createdBy: _string(json['createdBy']) ?? '',
    );
  }

  Announcement toEntity() {
    return Announcement(
      id: id,
      title: title,
      description: description,
      categoryTitle: categoryTitle,
      organizationName: organizationName,
      active: active,
      startDate: startDate,
      endDate: endDate,
      createdAt: createdAt,
      createdBy: createdBy,
    );
  }
}
