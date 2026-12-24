import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// An error reported by the `voxora` Edge Function or the connection to it.
class ApiFailure implements Exception {
  const ApiFailure(this.code, this.message, {this.canRetry = true});

  final String code;
  final String message;
  final bool canRetry;

  @override
  String toString() => 'ApiFailure($code): $message';
}

typedef JsonMap = Map<String, dynamic>;

/// Sends one request to the server and returns its JSON body.
typedef ApiTransport = Future<Object?> Function(JsonMap body);

/// Client for the server-side interview, resume, and repository functions.
class VoxoraApi {
  VoxoraApi(this._send, {this.timeout = const Duration(seconds: 120)});

  factory VoxoraApi.supabase(SupabaseClient client) => VoxoraApi((body) async {
    final response = await client.functions.invoke('voxora', body: body);
    return response.data;
  });

  final ApiTransport _send;
  final Duration timeout;

  Future<JsonMap> call(String action, [JsonMap body = const {}]) async {
    try {
      final data = await _send({...body, 'action': action}).timeout(timeout);
      if (data is JsonMap) return data;
      throw const ApiFailure('bad_response', 'The server sent an odd reply.');
    } on ApiFailure {
      rethrow;
    } on FunctionException catch (error) {
      throw _fromServer(error);
    } on TimeoutException {
      throw const ApiFailure(
        'timeout',
        'The server is taking too long. Try again.',
      );
    } catch (_) {
      throw const ApiFailure(
        'offline',
        'Could not reach VOXORA. Check your connection and try again.',
      );
    }
  }

  static ApiFailure _fromServer(FunctionException error) {
    if (error.details case {
      'error': {
        'code': final String code,
        'message': final String message,
        'retryable': final bool canRetry,
      },
    }) {
      return ApiFailure(code, message, canRetry: canRetry);
    }
    return error.status == 401
        ? const ApiFailure(
            'signed_out',
            'Your session expired. Sign in again.',
            canRetry: false,
          )
        : const ApiFailure('server_error', 'Something went wrong. Try again.');
  }
}
