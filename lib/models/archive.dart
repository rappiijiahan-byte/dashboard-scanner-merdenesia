class Archive {
  final int? id;
  final String title;
  final String? nikOwner;
  final int? categoryId;
  final String filePath;
  final String? thumbnailPath;
  final String? ocrContent;
  final String? dusun;
  final int isVerified;
  final int? fileSize;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // Joined fields
  final String? categoryName;

  Archive({
    this.id,
    required this.title,
    this.nikOwner,
    this.categoryId,
    required this.filePath,
    this.thumbnailPath,
    this.ocrContent,
    this.dusun,
    this.isVerified = 0,
    this.fileSize,
    DateTime? createdAt,
    this.updatedAt,
    this.categoryName,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'title': title,
      'nik_owner': nikOwner,
      'category_id': categoryId,
      'file_path': filePath,
      'thumbnail_path': thumbnailPath,
      'ocr_content': ocrContent,
      'dusun': dusun,
      'is_verified': isVerified,
      'file_size': fileSize,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory Archive.fromMap(Map<String, dynamic> map) {
    return Archive(
      id: map['id'] as int?,
      title: map['title'] as String,
      nikOwner: map['nik_owner'] as String?,
      categoryId: map['category_id'] as int?,
      filePath: map['file_path'] as String,
      thumbnailPath: map['thumbnail_path'] as String?,
      ocrContent: map['ocr_content'] as String?,
      dusun: map['dusun'] as String?,
      isVerified: (map['is_verified'] as int?) ?? 0,
      fileSize: map['file_size'] as int?,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'] as String)
          : null,
      categoryName: map['category_name'] as String?,
    );
  }

  Archive copyWith({
    int? id,
    String? title,
    String? nikOwner,
    int? categoryId,
    String? filePath,
    String? thumbnailPath,
    String? ocrContent,
    String? dusun,
    int? isVerified,
    int? fileSize,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? categoryName,
  }) {
    return Archive(
      id: id ?? this.id,
      title: title ?? this.title,
      nikOwner: nikOwner ?? this.nikOwner,
      categoryId: categoryId ?? this.categoryId,
      filePath: filePath ?? this.filePath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      ocrContent: ocrContent ?? this.ocrContent,
      dusun: dusun ?? this.dusun,
      isVerified: isVerified ?? this.isVerified,
      fileSize: fileSize ?? this.fileSize,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      categoryName: categoryName ?? this.categoryName,
    );
  }
}
