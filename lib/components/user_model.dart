class UserModel {
  final String name;
  final String department;
  final String role;
  final String uid;
  final bool isOnline;
  final String? isTypingTo;
  final String? profileImageUrl;

  UserModel({
    required this.name,
    required this.department,
    required this.role,
    required this.uid,
    required this.isOnline,
    this.isTypingTo,
    this.profileImageUrl,
  });

  factory UserModel.fromMap(Map<String, dynamic> data) {
    return UserModel(
      name: data['name'] ?? '',
      department: data['department'] ?? '',
      role: data['role'] ?? '',
      uid: data['uid'] ?? '',
      isOnline: data['isOnline'] ?? false,
      isTypingTo: data['isTypingTo'],
      profileImageUrl: data['profileImageUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'department': department,
      'role': role,
      'uid': uid,
      'isOnline': isOnline,
      'isTypingTo': isTypingTo,
      'profileImageUrl': profileImageUrl,
    };
  }

  UserModel copyWith({
    String? name,
    String? department,
    String? role,
    String? uid,
    bool? isOnline,
    String? isTypingTo,
    String? profileImageUrl,
  }) {
    return UserModel(
      name: name ?? this.name,
      department: department ?? this.department,
      role: role ?? this.role,
      uid: uid ?? this.uid,
      isOnline: isOnline ?? this.isOnline,
      isTypingTo: isTypingTo ?? this.isTypingTo,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
    );
  }
}
