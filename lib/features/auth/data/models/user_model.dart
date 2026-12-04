import 'package:equatable/equatable.dart';

import '../../../plans/data/models/plan_model.dart';
import '../../domain/entities/user.dart';

class UserModel extends Equatable {
  final String id;
  final String name;
  final String lastName;
  final String email;
  final String? phone;
  final PlanModel? plan;
  final String? avatar;

  const UserModel({
    required this.id,
    required this.name,
    required this.lastName,
    required this.email,
    this.phone,
    this.plan,
    this.avatar,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      name: json['name'] as String,
      lastName: json['lastName'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String?,
      plan: json['plan'] != null
          ? PlanModel.fromJson(json['plan'] as Map<String, dynamic>)
          : null,
      avatar: json['avatar'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'lastName': lastName,
      'email': email,
      if (phone != null) 'phone': phone,
      if (plan != null) 'plan': plan!.toJson(),
      if (avatar != null) 'avatar': avatar,
    };
  }

  User toEntity() {
    return User(
      id: id,
      name: name,
      lastName: lastName,
      email: email,
      phone: phone,
      plan: plan?.toEntity(),
      avatar: avatar,
    );
  }

  @override
  List<Object?> get props => [id, name, lastName, email, phone, plan, avatar];
}
