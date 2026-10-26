import 'package:dio/dio.dart';
import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _response(int status, Object? data) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: data),
  );
}

void main() {
  test('usa message e code do corpo da resposta', () {
    final failure = ApiFailure.from(
      _response(402, {
        'message': 'Transação negada',
        'code': 'PAYMENT_REFUSED',
      }),
    );

    expect(failure.message, 'Transação negada');
    expect(failure.code, 'PAYMENT_REFUSED');
    expect(failure.statusCode, 402);
  });

  test('timeout vira NETWORK_TIMEOUT', () {
    final failure = ApiFailure.from(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.receiveTimeout,
      ),
    );

    expect(failure.code, ApiFailure.networkTimeout);
  });

  test('erro desconhecido usa a mensagem padrão', () {
    final failure = ApiFailure.from(Exception('x'), fallback: 'Falhou');

    expect(failure.message, 'Falhou');
    expect(failure.code, isNull);
  });
}
