class AppReleaseModel {
  final int id;
  final String versionName;
  final int versionCode;
  final String apkUrl;
  final String releaseNotes;
  final bool isMandatory;
  final DateTime createdAt;

  const AppReleaseModel({
    required this.id,
    required this.versionName,
    required this.versionCode,
    required this.apkUrl,
    required this.releaseNotes,
    this.isMandatory = false,
    required this.createdAt,
  });

  factory AppReleaseModel.fromMap(Map<String, dynamic> map) {
    return AppReleaseModel(
      id: int.tryParse((map['id'] ?? 0).toString()) ?? 0,
      versionName: (map['version_name'] ?? '1.0.0').toString(),
      versionCode: int.tryParse((map['version_code'] ?? 1).toString()) ?? 1,
      apkUrl: (map['apk_url'] ?? '').toString(),
      releaseNotes: (map['release_notes'] ?? '').toString(),
      isMandatory: map['is_mandatory'] == true || map['is_mandatory'] == 1,
      createdAt: map['created_at'] != null
          ? (DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'version_name': versionName,
      'version_code': versionCode,
      'apk_url': apkUrl,
      'release_notes': releaseNotes,
      'is_mandatory': isMandatory,
    };
  }
}
