import 'package:freezed_annotation/freezed_annotation.dart';

part 'skill_file_info.freezed.dart';
part 'skill_file_info.g.dart';

/// Metadata of a single bundled skill file (Tier-3 resource).
/// Content is not included — fetch on demand via [SkillRepository.getFileContent].
@freezed
class SkillFileInfo with _$SkillFileInfo {
  const factory SkillFileInfo({
    required String id,
    required String filename,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _SkillFileInfo;

  factory SkillFileInfo.fromJson(Map<String, dynamic> json) =>
      _$SkillFileInfoFromJson(json);
}
