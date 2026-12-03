class UserProfile {
  const UserProfile({
    required this.name,
    required this.age,
    required this.hobbies,
    required this.readingGoals,
    this.birthday,
    this.gender,
    this.avatarKey = 'initials',
  });

  final String name;
  final int? age;
  final DateTime? birthday;
  final String? gender;
  final String avatarKey;
  final List<String> hobbies;
  final List<String> readingGoals;
}
