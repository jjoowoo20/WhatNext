class User {
  const User({
    required this.id,
    required this.email,
    required this.nickname,
    this.isDemo = false,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      email: json['email'] as String,
      nickname: json['nickname'] as String,
      isDemo: json['isDemo'] as bool? ?? false,
    );
  }

  final int id;
  final String email;
  final String nickname;

  /// 가입하지 않고 둘러보는 임시 계정. 하루가 지나면 서버에서 지워진다.
  final bool isDemo;
}
