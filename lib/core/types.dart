import 'package:dio/dio.dart';

typedef FutureGet = Future<Response> Function();
typedef FutureRefreshGet = Future<Response> Function(bool force);

class ApiForceSource {
  FutureRefreshGet futureGet;

  ApiForceSource({required this.futureGet});

  Future<Response> fetch(bool force) => futureGet(force);
}
