import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../printer/domain/entities/printer_device.dart';
import '../../domain/entities/lan_sync_models.dart';
import 'sync_crypto_service.dart';

class LanHttpException implements Exception {
  const LanHttpException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'LanHttpException($statusCode): $message';
}

/// Encrypted HTTP + WebSocket client talking to the **Host (`Kasir Utama`)**
/// over local Wi-Fi.
class LanClientTransport {
  LanClientTransport({Duration? timeout})
      : _timeout = timeout ?? const Duration(seconds: 6);

  final Duration _timeout;

  HttpClient _createClient() {
    return HttpClient()..connectionTimeout = _timeout;
  }

  Future<
      ({
        String peerToken,
        String hostId,
        String hostName,
        String storeId,
        int currentSeq,
        HostPrinterStatus printer,
      })> pair({
    required PairingPayload pairing,
    required String deviceId,
    required String deviceName,
  }) async {
    final HttpClient client = _createClient();
    try {
      final Uri uri = Uri.http('${pairing.ip}:${pairing.port}', '/v1/pair');
      final HttpClientRequest req =
          await client.postUrl(uri).timeout(_timeout);
      req.headers.contentType = ContentType.json;
      final String encrypted = await SyncCryptoService.encryptJson(
        <String, dynamic>{
          'token': pairing.token,
          'deviceId': deviceId,
          'deviceName': deviceName,
        },
        keyBase64: pairing.storeKeyBase64,
        aad: 'pair:${pairing.storeId}',
      );
      req.write(encrypted);

      final HttpClientResponse res = await req.close().timeout(_timeout);
      final String body = await utf8.decoder.bind(res).join();
      if (res.statusCode != HttpStatus.ok) {
        throw LanHttpException(res.statusCode, body);
      }

      final Map<String, dynamic> decoded = await SyncCryptoService.decryptJson(
        body,
        keyBase64: pairing.storeKeyBase64,
        aad: 'pair:${pairing.storeId}',
      );
      return (
        peerToken: '${decoded['peerToken'] ?? ''}',
        hostId: '${decoded['hostId'] ?? pairing.hostId}',
        hostName: '${decoded['hostName'] ?? pairing.hostName}',
        storeId: '${decoded['storeId'] ?? pairing.storeId}',
        currentSeq: (decoded['currentSeq'] as num?)?.toInt() ?? 0,
        printer: HostPrinterStatus.fromJson(
          Map<String, dynamic>.from(
            (decoded['printer'] as Map<dynamic, dynamic>?) ??
                const <String, dynamic>{},
          ),
        ),
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<({Map<String, dynamic> snapshot, HostPrinterStatus printer})>
      fetchBootstrap({
    required String ip,
    required int port,
    required String storeId,
    required String storeKeyBase64,
    required String deviceId,
    required String peerToken,
  }) async {
    final HttpClient client = _createClient();
    try {
      final Uri uri = Uri.http('$ip:$port', '/v1/sync/bootstrap');
      final HttpClientRequest req = await client.getUrl(uri).timeout(_timeout);
      req.headers
        ..set('x-device-id', deviceId)
        ..set('x-peer-token', peerToken);

      final HttpClientResponse res =
          await req.close().timeout(const Duration(seconds: 20));
      final String body = await utf8.decoder.bind(res).join();
      if (res.statusCode != HttpStatus.ok) {
        throw LanHttpException(res.statusCode, body);
      }

      final Map<String, dynamic> decoded = await SyncCryptoService.decryptJson(
        body,
        keyBase64: storeKeyBase64,
        aad: 'bootstrap:$storeId:$deviceId',
      );
      return (
        snapshot: Map<String, dynamic>.from(
          decoded['snapshot'] as Map<dynamic, dynamic>,
        ),
        printer: HostPrinterStatus.fromJson(
          Map<String, dynamic>.from(
            (decoded['printer'] as Map<dynamic, dynamic>?) ??
                const <String, dynamic>{},
          ),
        ),
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<
      ({
        List<String> ackedOpIds,
        List<String> rejectedOpIds,
        int latestSeq,
        HostPrinterStatus printer,
      })> pushOps({
    required String ip,
    required int port,
    required String storeId,
    required String storeKeyBase64,
    required String deviceId,
    required String peerToken,
    required List<SyncOp> ops,
  }) async {
    final HttpClient client = _createClient();
    try {
      final Uri uri = Uri.http('$ip:$port', '/v1/sync/push');
      final HttpClientRequest req =
          await client.postUrl(uri).timeout(_timeout);
      req.headers
        ..contentType = ContentType.json
        ..set('x-device-id', deviceId)
        ..set('x-peer-token', peerToken);

      final String encrypted = await SyncCryptoService.encryptJson(
        <String, dynamic>{
          'ops': ops.map((SyncOp o) => o.toJson()).toList(growable: false),
        },
        keyBase64: storeKeyBase64,
        aad: 'push:$storeId:$deviceId',
        compress: ops.length >= 10,
      );
      req.write(encrypted);

      final HttpClientResponse res = await req.close().timeout(_timeout);
      final String body = await utf8.decoder.bind(res).join();
      if (res.statusCode != HttpStatus.ok) {
        throw LanHttpException(res.statusCode, body);
      }

      final Map<String, dynamic> decoded = await SyncCryptoService.decryptJson(
        body,
        keyBase64: storeKeyBase64,
        aad: 'push:$storeId:$deviceId',
      );
      return (
        ackedOpIds: ((decoded['ackedOpIds'] as List<dynamic>?) ??
                const <dynamic>[])
            .map((Object? e) => '$e')
            .toList(growable: false),
        rejectedOpIds: ((decoded['rejectedOpIds'] as List<dynamic>?) ??
                const <dynamic>[])
            .map((Object? e) => '$e')
            .toList(growable: false),
        latestSeq: (decoded['latestSeq'] as num?)?.toInt() ?? 0,
        printer: HostPrinterStatus.fromJson(
          Map<String, dynamic>.from(
            (decoded['printer'] as Map<dynamic, dynamic>?) ??
                const <String, dynamic>{},
          ),
        ),
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<
      ({
        List<SyncOp> ops,
        int nextSeq,
        bool hasMore,
        HostPrinterStatus printer,
      })> pullOps({
    required String ip,
    required int port,
    required String storeId,
    required String storeKeyBase64,
    required String deviceId,
    required String peerToken,
    required int since,
    int limit = 200,
  }) async {
    final HttpClient client = _createClient();
    try {
      final Uri uri = Uri.http(
        '$ip:$port',
        '/v1/sync/pull',
        <String, String>{'since': '$since', 'limit': '$limit'},
      );
      final HttpClientRequest req = await client.getUrl(uri).timeout(_timeout);
      req.headers
        ..set('x-device-id', deviceId)
        ..set('x-peer-token', peerToken);

      final HttpClientResponse res = await req.close().timeout(_timeout);
      final String body = await utf8.decoder.bind(res).join();
      if (res.statusCode != HttpStatus.ok) {
        throw LanHttpException(res.statusCode, body);
      }

      final Map<String, dynamic> decoded = await SyncCryptoService.decryptJson(
        body,
        keyBase64: storeKeyBase64,
        aad: 'pull:$storeId:$deviceId',
      );
      final List<SyncOp> ops =
          ((decoded['ops'] as List<dynamic>?) ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(SyncOp.fromJson)
              .toList(growable: false);
      return (
        ops: ops,
        nextSeq: (decoded['nextSeq'] as num?)?.toInt() ?? since,
        hasMore: (decoded['hasMore'] as bool?) ?? false,
        printer: HostPrinterStatus.fromJson(
          Map<String, dynamic>.from(
            (decoded['printer'] as Map<dynamic, dynamic>?) ??
                const <String, dynamic>{},
          ),
        ),
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<void> sendPrintJob({
    required String ip,
    required int port,
    required String storeId,
    required String storeKeyBase64,
    required String deviceId,
    required String peerToken,
    required String jobId,
    required String kind,
    required Map<String, dynamic> payload,
    required StoreProfile store,
  }) async {
    final HttpClient client = _createClient();
    try {
      final Uri uri = Uri.http('$ip:$port', '/v1/print');
      final HttpClientRequest req =
          await client.postUrl(uri).timeout(_timeout);
      req.headers
        ..contentType = ContentType.json
        ..set('x-device-id', deviceId)
        ..set('x-peer-token', peerToken);

      final String encrypted = await SyncCryptoService.encryptJson(
        <String, dynamic>{
          'jobId': jobId,
          'kind': kind,
          'payload': payload,
          'store': <String, dynamic>{
            'name': store.name,
            'address': store.address,
            'phone': store.phone,
            'receiptFooter': store.receiptFooter,
          },
        },
        keyBase64: storeKeyBase64,
        aad: 'print:$storeId:$deviceId',
      );
      req.write(encrypted);

      final HttpClientResponse res =
          await req.close().timeout(const Duration(seconds: 20));
      final String body = await utf8.decoder.bind(res).join();
      if (res.statusCode != HttpStatus.ok) {
        String message = body;
        try {
          final Map<String, dynamic> dec = await SyncCryptoService.decryptJson(
            body,
            keyBase64: storeKeyBase64,
            aad: 'print:$storeId:$deviceId',
          );
          message = '${dec['message'] ?? body}';
        } on Object {
          // Keep raw message if unencrypted HTTP error.
        }
        throw LanHttpException(res.statusCode, message);
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<WebSocket> connectWebSocket({
    required String ip,
    required int port,
    required String deviceId,
    required String peerToken,
  }) {
    final Uri uri = Uri(
      scheme: 'ws',
      host: ip,
      port: port,
      path: '/v1/ws',
      queryParameters: <String, String>{
        'deviceId': deviceId,
        'peerToken': peerToken,
      },
    );
    return WebSocket.connect(uri.toString()).timeout(_timeout);
  }
}
