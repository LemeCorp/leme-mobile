




import 'package:dio/dio.dart';

class DioExceptionCustom {
  final String message;
  final int? statusCode;
  final String? statusMessage;
  DioExceptionCustom(this.message, {this.statusCode, this.statusMessage});    


  factory DioExceptionCustom.fromJson(Object obj) {
    final json = obj as DioException;
    return DioExceptionCustom(
      json.response?.data['message'] ?? 'Erro desconhecido',
      statusCode: json.response?.statusCode,
      statusMessage: json.response?.statusMessage,
    );
  }
}