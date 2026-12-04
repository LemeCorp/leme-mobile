import 'package:dio/dio.dart';

import '../models/login_response_model.dart';
import '../models/user_model.dart';

class AuthRemoteDataSource {
  final Dio _dio;

  AuthRemoteDataSource(this._dio);

  Future<LoginResponseModel> login({
    required String login,
    required String password,
  }) async {
    final response = await _dio.post('/auth/login', data: {
      'login': login.toLowerCase(),
      'password': password,
    });

    return LoginResponseModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<UserModel> register({
    required String name,
    required String lastName,
    required String email,
    required String phone,
    required String cpf,
    required String password,
    required String verificationToken,
  }) async {
    final response = await _dio.post('/users', data: {
      'name': name,
      'lastName': lastName,
      'email': email.toLowerCase(),
      'phone': phone,
      'cpf': cpf,
      'password': password,
      'verificationToken': verificationToken,
    });

    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> sendEmailVerificationCode({required String email}) async {
    await _dio.post('/auth/email-verification/send-code', data: {
      'email': email.toLowerCase(),
    });
  }

  Future<String> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    final response = await _dio.post('/auth/email-verification/verify', data: {
      'email': email.toLowerCase(),
      'code': code,
    });
    return (response.data as Map<String, dynamic>)['verificationToken'] as String;
  }

  Future<UserModel> updateUser({
    required String id,
    String? name,
    String? lastName,
    String? email,
    String? phone,
    String? currentPassword,
    String? password,
    String? avatar,
    bool clearAvatar = false,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (lastName != null) data['lastName'] = lastName;
    if (email != null) data['email'] = email;
    if (phone != null) data['phone'] = phone;
    if (currentPassword != null) data['currentPassword'] = currentPassword;
    if (password != null) data['password'] = password;
    // `null` explícito apaga o avatar; sem a chave, a API mantém o atual.
    if (clearAvatar) {
      data['avatar'] = null;
    } else if (avatar != null) {
      data['avatar'] = avatar;
    }

    final response = await _dio.put('/users/$id', data: data);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<UserModel> getUser(String id) async {
    final response = await _dio.get('/users/$id');
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> forgotPassword({required String email}) async {
    await _dio.post('/auth/forgot-password', data: {
      'email': email.toLowerCase(),
    });
  }

  Future<String> verifyResetCode({
    required String email,
    required String code,
  }) async {
    final response = await _dio.post('/auth/verify-code', data: {
      'email': email.toLowerCase(),
      'code': code,
    });
    return (response.data as Map<String, dynamic>)['resetToken'] as String;
  }

  Future<void> resetPassword({
    required String resetToken,
    required String password,
  }) async {
    await _dio.post('/auth/reset-password', data: {
      'resetToken': resetToken,
      'password': password,
    });
  }
}
