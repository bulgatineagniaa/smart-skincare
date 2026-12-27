class UserModel {
  final String id;
  final String name;
  final String email;
  final String skinType;
  final int confidence;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.skinType = '',
    this.confidence = 0,
  });

  UserModel copyWith({
    String? name,
    String? skinType,
    int? confidence,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email,
      skinType: skinType ?? this.skinType,
      confidence: confidence ?? this.confidence,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'skin_type': skinType,
      'confidence': confidence,
    };
  }

  factory UserModel.fromMap(Map map, {String email = ''}) {
    return UserModel(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      email: email,
      skinType: map['skin_type']?.toString() ?? '',
      confidence: (map['confidence'] as num?)?.toInt() ?? 0,
    );
  }
}