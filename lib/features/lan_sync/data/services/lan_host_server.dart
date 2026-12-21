import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/result.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../domain/entities/lan_sync_models.dart';
import '../mappers/sync_op_applier.dart';
import '../mappers/sync_snapshot_codec.dart';
import 'sync_crypto_service.dart';

typedef HostPrintJobExecutor = Future<Result<void>> Function({
  required String kind,
  required Map<String, dynamic> payload,
  required StoreProfile store,
});

/// Embedded local-Wi-Fi HTTP + WebSocket sync hub and FIFO Bluetooth print
/// bridge running on the **Host (`Kasir Utama`)** device.
class LanHostServer {
  LanHostServer({
    required AppDatabase db,
    required this.storeId,
    required this.hostId,
    required this.hostName,
    required this.storeKeyBase64,
    required this._printerStatusProvider,
    required this._printJobExecutor,
    this.onPeersChanged,
  })  : _db = db,
        _applier = SyncOpApplier(db);

  final AppDatabase _db;
  final SyncOpApplier _applier;
  final String storeId;
  final String hostId;
  final String hostName;
  final String storeKeyBase64;
  final HostPrinterStatus Function() _printerStatusProvider;
  final HostPrintJobExecutor _printJobExecutor;
  final VoidCallback? onPeersChanged;

  HttpServer? _server;
  String _pairingToken = SyncCryptoService.generatePairingToken();
  DateTime _pairingExpiresAt = DateTime.now().add(const Duration(minutes: 5));

  final Map<String, WebSocket> _wsClients = <String, WebSocket>{};
  final Queue<String> _recentPrintJobs = Queue<String>();
  Future<void> _printQueueTail = Future<void>.value();

  bool get isRunning => _server != null;
  int get port => _server?.port ?? 0;
  String get pairingToken => _pairingToken;
  DateTime get pairingExpiresAt => _pairingExpiresAt;
  int get connectedClientCount => _wsClients.length;

  /// Generates a fresh 6-digit pairing token valid for 5 minutes.
  String refreshPairingToken() {
    _pairingToken = SyncCryptoService.generatePairingToken();
    _pairingExpiresAt = DateTime.now().add(const Duration(minutes: 5));
    return _pairingToken;
  }

  Future<int> start({
    int port = 8765,
    InternetAddress? bindAddress,
  }) async {
    if (_server != null) return _server!.port;
    final InternetAddress address = bindAddress ?? InternetAddress.anyIPv4;
    try {
      _server = await HttpServer.bind(address, port, shared: true);
    } on SocketException {
      // Fallback to OS-assigned ephemeral port if 8765 is busy.
      _server = await HttpServer.bind(address, 0, shared: true);
    }
    _server!.listen(
      _handleRequest,
      onError: (_) {},
      cancelOnError: false,
    );
    return _server!.port;
  }

  Future<void> stop() async {
    final List<WebSocket> sockets = _wsClients.values.toList(growable: false);
    _wsClients.clear();
    for (final WebSocket ws in sockets) {
      unawaited(ws.close());
    }
    final HttpServer? active = _server;
    _server = null;
    if (active != null) {
      await active.close(force: true);
    }
  }

  Future<int> getLatestSeq() async {
    final QueryRow row = await _db
        .customSelect('SELECT COALESCE(MAX(seq), 0) AS max_seq FROM sync_journal')
        .getSingle();
    return row.read<int>('max_seq');
  }

  /// Broadcasts a lightweight encrypted sync tick & printer status update to
  /// all connected WebSocket Clients.
  Future<void> broadcastTick({String? excludeDeviceId}) async {
    if (_wsClients.isEmpty) return;
    final int seq = await getLatestSeq();
    final String frame = await SyncCryptoService.encryptJson(
      <String, dynamic>{
        'type': 'tick',
        'seq': seq,
        'printer': _printerStatusProvider().toJson(),
      },
      keyBase64: storeKeyBase64,
      aad: 'ws:$storeId',
    );
    final List<String> dead = <String>[];
    _wsClients.forEach((String deviceId, WebSocket ws) {
      if (deviceId == excludeDeviceId) return;
      try {
        if (ws.readyState == WebSocket.open) {
          ws.add(frame);
        } else {
          dead.add(deviceId);
        }
      } on Object {
        dead.add(deviceId);
      }
    });
    for (final String id in dead) {
      _wsClients.remove(id);
    }
  }

  Future<void> disconnectPeerSocket(String deviceId) async {
    final WebSocket? ws = _wsClients.remove(deviceId);
    if (ws != null) {
      unawaited(ws.close(WebSocketStatus.policyViolation, 'revoked'));
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final String path = request.uri.path;
    final String method = request.method;

    try {
      if (method == 'GET' && path == '/v1/health') {
        await _sendPlainJson(request.response, HttpStatus.ok, <String, dynamic>{
          'v': 1,
          'storeId': storeId,
          'hostId': hostId,
          'hostName': hostName,
        });
        return;
      }

      if (method == 'POST' && path == '/v1/pair') {
        await _handlePair(request);
        return;
      }

      if (method == 'GET' && path == '/v1/ws') {
        await _handleWebSocket(request);
        return;
      }

      final SyncPeerRow? peer = await _authenticatePeer(request);
      if (peer == null) {
        await _sendPlainJson(
          request.response,
          HttpStatus.unauthorized,
          <String, dynamic>{'error': 'unauthorized'},
        );
        return;
      }
      if (peer.isRevoked) {
        await _sendPlainJson(
          request.response,
          HttpStatus.forbidden,
          <String, dynamic>{'error': 'revoked'},
        );
        return;
      }

      if (method == 'GET' && path == '/v1/sync/bootstrap') {
        await _handleBootstrap(request, peer);
      } else if (method == 'POST' && path == '/v1/sync/push') {
        await _handlePush(request, peer);
      } else if (method == 'GET' && path == '/v1/sync/pull') {
        await _handlePull(request, peer);
      } else if (method == 'POST' && path == '/v1/print') {
        await _handlePrint(request, peer);
      } else {
        await _sendPlainJson(
          request.response,
          HttpStatus.notFound,
          <String, dynamic>{'error': 'not_found'},
        );
      }
    } on Object catch (error) {
      try {
        await _sendPlainJson(
          request.response,
          HttpStatus.internalServerError,
          <String, dynamic>{'error': error.toString()},
        );
      } on Object {
        // Response already closed.
      }
    }
  }

  Future<SyncPeerRow?> _authenticatePeer(HttpRequest request) async {
    final String deviceId =
        request.headers.value('x-device-id') ??
            request.uri.queryParameters['deviceId'] ??
            '';
    final String peerToken =
        request.headers.value('x-peer-token') ??
            request.uri.queryParameters['peerToken'] ??
            '';
    if (deviceId.isEmpty || peerToken.isEmpty) return null;

    final SyncPeerRow? row = await (_db.select(_db.syncPeers)
          ..where(($SyncPeersTable t) => t.deviceId.equals(deviceId)))
        .getSingleOrNull();
    if (row == null || row.peerToken != peerToken) return null;
    return row;
  }

  Future<void> _handlePair(HttpRequest request) async {
    final String rawBody = await utf8.decoder.bind(request).join();
    final Map<String, dynamic> body;
    try {
      body = await SyncCryptoService.decryptJson(
        rawBody,
        keyBase64: storeKeyBase64,
        aad: 'pair:$storeId',
      );
    } on Object {
      await _sendPlainJson(
        request.response,
        HttpStatus.unauthorized,
        <String, dynamic>{'error': 'invalid_key'},
      );
      return;
    }

    final String token = '${body['token'] ?? ''}'.trim();
    final String deviceId = '${body['deviceId'] ?? ''}'.trim();
    final String deviceName = '${body['deviceName'] ?? 'Kasir'}'.trim();

    if (deviceId.isEmpty ||
        token != _pairingToken ||
        DateTime.now().isAfter(_pairingExpiresAt)) {
      await _sendPlainJson(
        request.response,
        HttpStatus.forbidden,
        <String, dynamic>{'error': 'invalid_or_expired_token'},
      );
      return;
    }

    final String peerToken = SyncCryptoService.generatePeerToken();
    final String nowIso = DateTime.now().toUtc().toIso8601String();
    await _db.into(_db.syncPeers).insertOnConflictUpdate(
          SyncPeersCompanion.insert(
            deviceId: deviceId,
            deviceName: deviceName.isEmpty ? 'Kasir' : deviceName,
            peerToken: peerToken,
            pairedAt: nowIso,
            lastSeenAt: Value<String?>(nowIso),
            isRevoked: const Value<bool>(false),
          ),
        );
    onPeersChanged?.call();

    final int latestSeq = await getLatestSeq();
    await _sendEncryptedJson(
      request.response,
      HttpStatus.ok,
      aad: 'pair:$storeId',
      payload: <String, dynamic>{
        'peerToken': peerToken,
        'storeId': storeId,
        'hostId': hostId,
        'hostName': hostName,
        'currentSeq': latestSeq,
        'printer': _printerStatusProvider().toJson(),
      },
    );
  }

  Future<void> _handleBootstrap(HttpRequest request, SyncPeerRow peer) async {
    final Map<String, dynamic> snapshot =
        await SyncSnapshotCodec.buildHostSnapshot(_db);
    final int currentSeq = (snapshot['currentSeq'] as num?)?.toInt() ?? 0;
    await (_db.update(_db.syncPeers)
          ..where(($SyncPeersTable t) => t.deviceId.equals(peer.deviceId)))
        .write(
      SyncPeersCompanion(
        lastSeenAt: Value<String?>(DateTime.now().toUtc().toIso8601String()),
        lastPulledSeq: Value<int>(currentSeq),
      ),
    );
    onPeersChanged?.call();

    await _sendEncryptedJson(
      request.response,
      HttpStatus.ok,
      aad: 'bootstrap:$storeId:${peer.deviceId}',
      compress: true,
      payload: <String, dynamic>{
        'snapshot': snapshot,
        'printer': _printerStatusProvider().toJson(),
      },
    );
  }

  Future<void> _handlePush(HttpRequest request, SyncPeerRow peer) async {
    final String rawBody = await utf8.decoder.bind(request).join();
    final Map<String, dynamic> body;
    try {
      body = await SyncCryptoService.decryptJson(
        rawBody,
        keyBase64: storeKeyBase64,
        aad: 'push:$storeId:${peer.deviceId}',
      );
    } on Object {
      await _sendPlainJson(
        request.response,
        HttpStatus.unauthorized,
        <String, dynamic>{'error': 'decrypt_failed'},
      );
      return;
    }

    final List<dynamic> rawOps =
        (body['ops'] as List<dynamic>?) ?? const <dynamic>[];
    final List<String> ackedOpIds = <String>[];
    final List<String> rejectedOpIds = <String>[];
    bool anyApplied = false;

    for (final Map<String, dynamic> rawOp
        in rawOps.whereType<Map<String, dynamic>>()) {
      try {
        final SyncOp op = SyncOp.fromJson(rawOp);
        final ({ClientOpApplyStatus status, int? seq}) outcome =
            await _applier.applyAndJournalFromClient(op);
        switch (outcome.status) {
          case ClientOpApplyStatus.applied:
            ackedOpIds.add(op.opId);
            anyApplied = true;
          case ClientOpApplyStatus.duplicate:
            ackedOpIds.add(op.opId);
          case ClientOpApplyStatus.forbidden:
            rejectedOpIds.add(op.opId);
        }
      } on Object {
        final String opId = '${rawOp['opId'] ?? ''}';
        if (opId.isNotEmpty) {
          rejectedOpIds.add(opId);
        }
      }
    }

    await (_db.update(_db.syncPeers)
          ..where(($SyncPeersTable t) => t.deviceId.equals(peer.deviceId)))
        .write(
      SyncPeersCompanion(
        lastSeenAt: Value<String?>(DateTime.now().toUtc().toIso8601String()),
      ),
    );
    onPeersChanged?.call();

    final int latestSeq = await getLatestSeq();
    await _sendEncryptedJson(
      request.response,
      HttpStatus.ok,
      aad: 'push:$storeId:${peer.deviceId}',
      payload: <String, dynamic>{
        'ackedOpIds': ackedOpIds,
        'rejectedOpIds': rejectedOpIds,
        'latestSeq': latestSeq,
        'printer': _printerStatusProvider().toJson(),
      },
    );

    if (anyApplied) {
      unawaited(broadcastTick(excludeDeviceId: peer.deviceId));
    }
  }

  Future<void> _handlePull(HttpRequest request, SyncPeerRow peer) async {
    final int since =
        int.tryParse(request.uri.queryParameters['since'] ?? '0') ?? 0;
    final int limit =
        (int.tryParse(request.uri.queryParameters['limit'] ?? '200') ?? 200)
            .clamp(1, 500);

    // Check if journal compaction invalidated the client's cursor.
    if (since > 0) {
      final QueryRow minRow = await _db
          .customSelect(
            'SELECT COALESCE(MIN(seq), 0) AS min_seq FROM sync_journal',
          )
          .getSingle();
      final int minSeq = minRow.read<int>('min_seq');
      if (minSeq > 0 && since < minSeq - 1) {
        await _sendPlainJson(
          request.response,
          HttpStatus.gone,
          <String, dynamic>{'error': 'resync_required'},
        );
        return;
      }
    }

    final List<SyncJournalRow> rows = await (_db.select(_db.syncJournal)
          ..where(($SyncJournalTable t) => t.seq.isBiggerThanValue(since))
          ..orderBy(<OrderingTerm Function($SyncJournalTable)>[
            ($SyncJournalTable t) => OrderingTerm.asc(t.seq),
          ])
          ..limit(limit + 1))
        .get();

    final bool hasMore = rows.length > limit;
    final List<SyncJournalRow> pageRows =
        rows.take(limit).toList(growable: false);
    final int nextSeq = pageRows.isEmpty ? since : pageRows.last.seq;

    final List<Map<String, dynamic>> ops = pageRows
        .map(
          (SyncJournalRow r) => <String, dynamic>{
            'seq': r.seq,
            'opId': r.opId,
            'opType': r.opType,
            'entitySyncId': r.entitySyncId,
            'originDeviceId': r.originDeviceId,
            'hlc': r.hlc,
            'payload': jsonDecode(r.payloadJson),
          },
        )
        .toList(growable: false);

    await (_db.update(_db.syncPeers)
          ..where(($SyncPeersTable t) => t.deviceId.equals(peer.deviceId)))
        .write(
      SyncPeersCompanion(
        lastSeenAt: Value<String?>(DateTime.now().toUtc().toIso8601String()),
        lastPulledSeq: Value<int>(nextSeq),
      ),
    );
    onPeersChanged?.call();

    await _sendEncryptedJson(
      request.response,
      HttpStatus.ok,
      aad: 'pull:$storeId:${peer.deviceId}',
      compress: ops.length >= 20,
      payload: <String, dynamic>{
        'ops': ops,
        'nextSeq': nextSeq,
        'hasMore': hasMore,
        'printer': _printerStatusProvider().toJson(),
      },
    );
  }

  Future<void> _handlePrint(HttpRequest request, SyncPeerRow peer) async {
    final String rawBody = await utf8.decoder.bind(request).join();
    final Map<String, dynamic> body;
    try {
      body = await SyncCryptoService.decryptJson(
        rawBody,
        keyBase64: storeKeyBase64,
        aad: 'print:$storeId:${peer.deviceId}',
      );
    } on Object {
      await _sendPlainJson(
        request.response,
        HttpStatus.unauthorized,
        <String, dynamic>{'error': 'decrypt_failed'},
      );
      return;
    }

    final String jobId = '${body['jobId'] ?? ''}'.trim();
    final String kind = '${body['kind'] ?? ''}'.trim();
    final Map<String, dynamic> payload = Map<String, dynamic>.from(
      (body['payload'] as Map<dynamic, dynamic>?) ?? const <String, dynamic>{},
    );
    final Map<String, dynamic> storeMap = Map<String, dynamic>.from(
      (body['store'] as Map<dynamic, dynamic>?) ?? const <String, dynamic>{},
    );
    final StoreProfile store = StoreProfile(
      name: '${storeMap['name'] ?? ''}',
      address: '${storeMap['address'] ?? ''}',
      phone: '${storeMap['phone'] ?? ''}',
      receiptFooter: '${storeMap['receiptFooter'] ?? ''}',
    );

    if (jobId.isNotEmpty && _recentPrintJobs.contains(jobId)) {
      await _sendEncryptedJson(
        request.response,
        HttpStatus.ok,
        aad: 'print:$storeId:${peer.deviceId}',
        payload: <String, dynamic>{'status': 'printed', 'duplicate': true},
      );
      return;
    }

    // Execute print job through sequential FIFO queue to prevent Bluetooth collisions.
    final Completer<Result<void>> completer = Completer<Result<void>>();
    _printQueueTail = _printQueueTail.then((_) async {
      try {
        final Result<void> res = await _printJobExecutor(
          kind: kind,
          payload: payload,
          store: store,
        );
        if (res.isSuccess && jobId.isNotEmpty) {
          _recentPrintJobs.addLast(jobId);
          while (_recentPrintJobs.length > 50) {
            _recentPrintJobs.removeFirst();
          }
        }
        completer.complete(res);
      } on Object catch (error) {
        completer.completeError(error);
      }
    });

    final Result<void> result = await completer.future;
    await result.fold(
      onSuccess: (_) => _sendEncryptedJson(
        request.response,
        HttpStatus.ok,
        aad: 'print:$storeId:${peer.deviceId}',
        payload: <String, dynamic>{'status': 'printed'},
      ),
      onFailure: (failure) => _sendEncryptedJson(
        request.response,
        HttpStatus.serviceUnavailable,
        aad: 'print:$storeId:${peer.deviceId}',
        payload: <String, dynamic>{
          'status': 'error',
          'message': failure.message,
        },
      ),
    );
  }

  Future<void> _handleWebSocket(HttpRequest request) async {
    final SyncPeerRow? peer = await _authenticatePeer(request);
    if (peer == null || peer.isRevoked) {
      request.response.statusCode = HttpStatus.unauthorized;
      await request.response.close();
      return;
    }

    // ignore: close_sinks
    final WebSocket ws = await WebSocketTransformer.upgrade(request);
    final WebSocket? previous = _wsClients.remove(peer.deviceId);
    if (previous != null) {
      unawaited(previous.close());
    }
    _wsClients[peer.deviceId] = ws;
    onPeersChanged?.call();

    // Send initial status frame with latest seq + Host printer status.
    final int seq = await getLatestSeq();
    final String hello = await SyncCryptoService.encryptJson(
      <String, dynamic>{
        'type': 'hello',
        'seq': seq,
        'printer': _printerStatusProvider().toJson(),
      },
      keyBase64: storeKeyBase64,
      aad: 'ws:$storeId',
    );
    ws.add(hello);

    ws.listen(
      (_) {},
      onDone: () {
        if (_wsClients[peer.deviceId] == ws) {
          _wsClients.remove(peer.deviceId);
          onPeersChanged?.call();
        }
      },
      onError: (_) {
        if (_wsClients[peer.deviceId] == ws) {
          _wsClients.remove(peer.deviceId);
          onPeersChanged?.call();
        }
      },
      cancelOnError: true,
    );
  }

  Future<void> _sendPlainJson(
    HttpResponse response,
    int statusCode,
    Map<String, dynamic> body,
  ) async {
    response
      ..statusCode = statusCode
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await response.close();
  }

  Future<void> _sendEncryptedJson(
    HttpResponse response,
    int statusCode, {
    required String aad,
    required Map<String, dynamic> payload,
    bool compress = false,
  }) async {
    final String encrypted = await SyncCryptoService.encryptJson(
      payload,
      keyBase64: storeKeyBase64,
      aad: aad,
      compress: compress,
    );
    response
      ..statusCode = statusCode
      ..headers.contentType = ContentType.json
      ..write(encrypted);
    await response.close();
  }
}

typedef VoidCallback = void Function();
