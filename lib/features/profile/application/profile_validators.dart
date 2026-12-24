/// Validation rules and limits for the Profile form.
abstract final class ProfileValidators {
  static const int maxNameLength = 80;
  static const int maxFieldLength = 100;
  static const int maxIntroductionLength = 280;
  static const int maxSkillLength = 40;
  static const int maxSkills = 30;

  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Enter your full name';
    if (name.length < 2) return 'Name must be at least 2 characters';
    if (name.length > maxNameLength) {
      return 'Keep your name under $maxNameLength characters';
    }
    return null;
  }

  static String? optionalText(String? value) {
    if ((value?.trim().length ?? 0) > maxFieldLength) {
      return 'Keep this under $maxFieldLength characters';
    }
    return null;
  }

  static String? introduction(String? value) {
    if ((value?.trim().length ?? 0) > maxIntroductionLength) {
      return 'Keep your introduction under $maxIntroductionLength characters';
    }
    return null;
  }

  /// Validates [value] as an addition to the [existing] skills.
  static String? newSkill(String value, List<String> existing) {
    final skill = value.trim();
    if (skill.isEmpty) return 'Enter a skill to add';
    if (skill.length > maxSkillLength) {
      return 'Keep skills under $maxSkillLength characters';
    }
    if (existing.length >= maxSkills) return 'You can add up to $maxSkills';
    if (containsSkill(existing, skill)) return '$skill is already added';
    return null;
  }

  static bool containsSkill(List<String> skills, String candidate) =>
      skills.any((skill) => skill.toLowerCase() == candidate.toLowerCase());
}
