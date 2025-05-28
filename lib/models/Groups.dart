class Group {
  final String name;
  final String code;
  final String adminId;
  final String description;

  Group({
    required this.name,
    required this.code,
    required this.adminId,
    required this.description,
  });

  factory Group.fromJson(Map<String, dynamic> json) {
    return Group(
      // Explicitly cast to String and provide a default if null
      name: json['name'] as String? ?? '',
      code: json['code'] as String? ?? '',
      adminId: json['adminId'] as String? ?? '',
      description: json['description'] as String? ?? '', // Already done, but added explicit cast
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'code': code,
      'adminId': adminId,
      'description': description,
    };
  }
}