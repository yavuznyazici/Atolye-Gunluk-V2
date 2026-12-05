class WorkRecord {
  final int? id;
  final String type; // fault, pending
  final String title;
  final String description;
  final String location;
  final DateTime createdAt;
  final DateTime? completedAt;
  final DateTime? deletedAt;
  final String status; // open, completed, deleted
  final String? photoPath;
  final int sortOrder;

  const WorkRecord({
    this.id,
    required this.type,
    required this.title,
    this.description = '',
    this.location = '',
    required this.createdAt,
    this.completedAt,
    this.deletedAt,
    this.status = 'open',
    this.photoPath,
    this.sortOrder = 0,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'type': type,
        'title': title,
        'description': description,
        'location': location,
        'created_at': createdAt.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
        'deleted_at': deletedAt?.toIso8601String(),
        'status': status,
        'photo_path': photoPath,
        'sort_order': sortOrder,
      };

  factory WorkRecord.fromMap(Map<String, Object?> map) => WorkRecord(
        id: map['id'] as int?,
        type: map['type'] as String,
        title: map['title'] as String,
        description: (map['description'] as String?) ?? '',
        location: (map['location'] as String?) ?? '',
        createdAt: DateTime.parse(map['created_at'] as String),
        completedAt: map['completed_at'] == null
            ? null
            : DateTime.parse(map['completed_at'] as String),
        deletedAt: map['deleted_at'] == null
            ? null
            : DateTime.parse(map['deleted_at'] as String),
        status: (map['status'] as String?) ?? 'open',
        photoPath: map['photo_path'] as String?,
        sortOrder: (map['sort_order'] as int?) ?? 0,
      );

  WorkRecord copyWith({
    String? type,
    String? title,
    DateTime? createdAt,
    String? description,
    String? location,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    String? status,
    String? photoPath,
    int? sortOrder,
  }) =>
      WorkRecord(
        id: id,
        type: type ?? this.type,
        title: title ?? this.title,
        description: description ?? this.description,
        location: location ?? this.location,
        createdAt: createdAt ?? this.createdAt,
        completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
        deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
        status: status ?? this.status,
        photoPath: photoPath ?? this.photoPath,
        sortOrder: sortOrder ?? this.sortOrder,
      );
}
