import 'dart:convert';

class UserModel {
  final String name;
  final String email;
  final String role;
  String? phone;

  /// For patients: the caregiver's email they are linked to
  String? linkedCaregiverEmail;
  String? linkedCaregiverName;
  String? linkedCaregiverPhone;
  String? linkedCaregiverRelation;

  /// For caregivers: list of patient emails linked to them
  List<String> linkedPatientEmails;

  UserModel({
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.linkedCaregiverEmail,
    this.linkedCaregiverName,
    this.linkedCaregiverPhone,
    this.linkedCaregiverRelation,
    List<String>? linkedPatientEmails,
  }) : linkedPatientEmails = linkedPatientEmails ?? [];

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'role': role,
        'phone': phone,
        'linkedCaregiverEmail': linkedCaregiverEmail,
        'linkedCaregiverName': linkedCaregiverName,
        'linkedCaregiverPhone': linkedCaregiverPhone,
        'linkedCaregiverRelation': linkedCaregiverRelation,
        'linkedPatientEmails': linkedPatientEmails,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        name: json['name'] ?? '',
        email: json['email'] ?? '',
        role: json['role'] ?? 'patient',
        phone: json['phone'],
        linkedCaregiverEmail: json['linkedCaregiverEmail'],
        linkedCaregiverName: json['linkedCaregiverName'],
        linkedCaregiverPhone: json['linkedCaregiverPhone'],
        linkedCaregiverRelation: json['linkedCaregiverRelation'],
        linkedPatientEmails: json['linkedPatientEmails'] != null
            ? List<String>.from(json['linkedPatientEmails'])
            : [],
      );

  String encode() => jsonEncode(toJson());

  static UserModel decode(String source) =>
      UserModel.fromJson(jsonDecode(source));
}