import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/security/secure_storage_service.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../printer/domain/repositories/printer_repository.dart';
import '../../domain/entities/lan_sync_models.dart';
import '../../domain/repositories/lan_sync_repository.dart';
import '../mappers/sync_op_applier.dart';
import '../mappers/sync_snapshot_codec.dart';
import '../services/hlc_clock.dart';
import '../services/lan_client_transport.dart';
import '../services/lan_discovery_service.dart';
import '../services/lan_foreground_bridge.dart';
import '../services/lan_host_server.dart';
import '../services/sync_crypto_service.dart';

class LanSyncRepositoryImpl implements LanSyncRepository {
  LanSyncRepositoryImpl({
    required AppDatabase db,
    required this._secureStorage,
    required this._printerRepository,
    LanDiscoveryService? discoveryService,
    LanClientTransport? clientTransport,
    LanForegroundBridge? foregroundBridge,
    this._enableWakelock = true,
  })  : _db = db,
        _discovery = discoveryService ?? BonsoirLanDiscoveryService(),
        _transport = clientTransport ?? LanClientTransport(),
        _foregroundBridge =
            foregroundBridge ?? MethodChannelLanForegroundBridge(),
        _applier = SyncOpApplier(db);

  static const String _keyConfig = 'lan_sync_config_v1';
  static const String _keyStoreSecret = 'lan_sync_store_key_v1';
  static const String _keyPeerToken = 'lan_sync_peer_token_v1';

  final AppDatabase _db;
  final SecureStorageService _secureStorage;
  final PrinterRepository _printerRepository;
  final LanDiscoveryService _discovery;
  final LanClientTransport _transport;
  final LanForegroundBridge _foregroundBridge;
  final SyncOpApplier _applier;
  final bool _enableWakelock;

  final StreamController<LanSyncRuntimeSnapshot> _snapshotController =
      StreamController<LanSyncRuntimeSnapshot>.broadcast();
  LanSyncRuntimeSnapshot _snapshot = const LanSyncRuntimeSnapshot();

  LanHostServer? _hostServer;
  WebSocket? _clientWs;
  StreamSubscription<void>? _localActivitySub;
  StreamSubscription<List<SyncPeerRow>>? _peersSub;
  StreamSubscription<int>? _outboxCountSub;
  StreamSubscription<DiscoveredLanHost>? _discoverySub;
  Timer? _autoSyncDebounce;
  Timer? _reconnectTimer;
  bool _isSyncing = false;
  bool _isDisposed = false;
  String? _cachedStoreKey;
  String? _cachedPeerToken;
  HostPrinterStatus _localPrinterStatus = const HostPrinterStatus();

  @override
  LanSyncRuntimeSnapshot get currentSnapshot => _snapshot;

  @override
  Stream<LanSyncRuntimeSnapshot> watchSnapshot() => _snapshotController.stream;

  void _emit(LanSyncRuntimeSnapshot next) {
    _snapshot = next;
    if (!_snapshotController.isClosed) {
      _snapshotController.add(next);
    }
  }

  Future<LanSyncConfig> _readConfig() async {
    final SettingRow? row = await (_db.select(_db.settings)
          ..where(($SettingsTable t) => t.key.equals(_keyConfig)))
        .getSingleOrNull();
    if (row == null) {
      final String deviceId = SyncIdGenerator.newId();
      final LanSyncConfig initial = LanSyncConfig(
        deviceId: deviceId,
        deviceName: 'Kasir',
      );
      await _writeConfig(initial);
      return initial;
    }
    try {
      final Object? decoded = jsonDecode(row.value);
      final Map<String, dynamic> map = decoded is String
          ? Map<String, dynamic>.from(jsonDecode(decoded) as Map<dynamic, dynamic>)
          : Map<String, dynamic>.from(decoded as Map<dynamic, dynamic>);
      final String deviceId = '${map['deviceId'] ?? ''}'.trim();
      return LanSyncConfig(
        role: LanSyncRole.fromString(map['role'] as String?),
        deviceId: deviceId.isEmpty ? SyncIdGenerator.newId() : deviceId,
        deviceName: '${map['deviceName'] ?? 'Kasir'}',
        storeId: '${map['storeId'] ?? ''}',
        hostId: '${map['hostId'] ?? ''}',
        hostName: '${map['hostName'] ?? ''}',
        hostIp: '${map['hostIp'] ?? ''}',
        hostPort: (map['hostPort'] as num?)?.toInt() ?? 8765,
        lastPulledSeq: (map['lastPulledSeq'] as num?)?.toInt() ?? 0,
      );
    } on Object {
      final LanSyncConfig fallback = LanSyncConfig(
        deviceId: SyncIdGenerator.newId(),
        deviceName: 'Kasir',
      );
      await _writeConfig(fallback);
      return fallback;
    }
  }

  Future<void> _writeConfig(LanSyncConfig config) async {
    final Map<String, dynamic> map = <String, dynamic>{
      'role': config.role.name,
      'deviceId': config.deviceId,
      'deviceName': config.deviceName,
      'storeId': config.storeId,
      'hostId': config.hostId,
      'hostName': config.hostName,
      'hostIp': config.hostIp,
      'hostPort': config.hostPort,
      'lastPulledSeq': config.lastPulledSeq,
    };
    await _db.into(_db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(key: _keyConfig, value: jsonEncode(map)),
        );
  }

  void _attachDbWatchers() {
    _localActivitySub ??= _db.localSyncActivity.listen((_) {
      if (_isDisposed) return;
      if (_snapshot.role == LanSyncRole.host) {
        unawaited(_hostServer?.broadcastTick());
      } else if (_snapshot.role == LanSyncRole.client) {
        _autoSyncDebounce?.cancel();
        _autoSyncDebounce = Timer(const Duration(milliseconds: 250), () {
          unawaited(syncNow());
        });
      }
    });

    _outboxCountSub ??= _watchPendingOutboxCount().listen((int count) {
      if (_isDisposed) return;
      if (count != _snapshot.pendingOutboxCount) {
        _emit(_snapshot.copyWith(pendingOutboxCount: count));
      }
    });
  }

  Stream<int> _watchPendingOutboxCount() {
    final Expression<int> countExp = _db.syncOutbox.id.count();
    final JoinedSelectStatement<$SyncOutboxTable, SyncOutboxRow> q =
        _db.selectOnly(_db.syncOutbox)
          ..addColumns(<Expression<Object>>[countExp])
          ..where(_db.syncOutbox.ackedAt.isNull());
    return q.watchSingle().map((TypedResult row) => row.read(countExp) ?? 0);
  }

  void _attachPeersWatcher() {
    unawaited(_peersSub?.cancel());
    _peersSub = (_db.select(_db.syncPeers)
          ..orderBy(<OrderingTerm Function($SyncPeersTable)>[
            ($SyncPeersTable t) => OrderingTerm.desc(t.pairedAt),
          ]))
        .watch()
        .listen((List<SyncPeerRow> rows) {
      if (_isDisposed) return;
      final List<SyncPeerInfo> peers = rows
          .where((SyncPeerRow r) => !r.isRevoked)
          .map(
            (SyncPeerRow r) => SyncPeerInfo(
              deviceId: r.deviceId,
              deviceName: r.deviceName,
              pairedAt: DateTime.tryParse(r.pairedAt) ?? DateTime.now(),
              lastSeenAt:
                  r.lastSeenAt == null ? null : DateTime.tryParse(r.lastSeenAt!),
              lastPulledSeq: r.lastPulledSeq,
              isRevoked: r.isRevoked,
            ),
          )
          .toList(growable: false);
      final int liveCount = _hostServer?.connectedClientCount ?? 0;
      _emit(
        _snapshot.copyWith(
          peers: peers,
          connectedPeerCount: liveCount,
        ),
      );
      if (_hostServer != null) {
        unawaited(
          _foregroundBridge.updateHostNotification(
            title: 'Kasira · Kasir Utama Aktif',
            subtitle: liveCount > 0
                ? '$liveCount perangkat terhubung'
                : 'Menunggu perangkat kasir di Wi-Fi',
          ),
        );
      }
    });
  }

  @override
  Future<void> initialize() async {
    final LanSyncConfig config = await _readConfig();
    _db.configureSyncContext(role: config.role, deviceId: config.deviceId);
    _emit(_snapshot.copyWith(config: config));

    // Skip secure-storage key reads and SQLite outbox watchers in standalone
    // mode so cold start stays zero-overhead for single-device shops.
    if (config.role == LanSyncRole.standalone) {
      return;
    }

    _attachDbWatchers();
    final (String? storeKey, String? peerToken) = await (
      _secureStorage.readString(_keyStoreSecret),
      _secureStorage.readString(_keyPeerToken),
    ).wait;
    _cachedStoreKey = storeKey;
    _cachedPeerToken = peerToken;

    if (config.role == LanSyncRole.host) {
      await startHost(
        hostName: config.hostName.isNotEmpty ? config.hostName : 'Kasir Utama',
        preferredPort: config.hostPort > 0 ? config.hostPort : 8765,
      );
    } else if (config.role == LanSyncRole.client &&
        config.storeId.isNotEmpty &&
        (_cachedStoreKey ?? '').isNotEmpty &&
        (_cachedPeerToken ?? '').isNotEmpty) {
      _startClientBackgroundServices(config);
      unawaited(syncNow());
    }
  }

  @override
  Future<Result<PairingPayload>> startHost({
    String? hostName,
    int preferredPort = 8765,
    InternetAddress? bindAddress,
  }) async {
    await _stopClientBackgroundServices();
    await _stopHostServices();

    try {
      LanSyncConfig config = await _readConfig();
      final String storeId = config.storeId.isNotEmpty
          ? config.storeId
          : SyncIdGenerator.newId();
      String? storeKey =
          _cachedStoreKey ?? await _secureStorage.readString(_keyStoreSecret);
      if (storeKey == null || storeKey.isEmpty) {
        storeKey = SyncCryptoService.generateStoreKeyBase64();
        await _secureStorage.writeString(_keyStoreSecret, storeKey);
      }
      _cachedStoreKey = storeKey;

      final String resolvedName =
          (hostName != null && hostName.trim().isNotEmpty)
              ? hostName.trim()
              : (config.hostName.isNotEmpty ? config.hostName : 'Kasir Utama');

      final LanHostServer server = LanHostServer(
        db: _db,
        storeId: storeId,
        hostId: config.deviceId,
        hostName: resolvedName,
        storeKeyBase64: storeKey,
        printerStatusProvider: () => _localPrinterStatus,
        printJobExecutor: _executeHostPrintJob,
        onPeersChanged: () {
          if (_isDisposed) return;
          final int live = _hostServer?.connectedClientCount ?? 0;
          _emit(_snapshot.copyWith(connectedPeerCount: live));
        },
      );

      final int boundPort = await server.start(
        port: preferredPort,
        bindAddress: bindAddress,
      );
      _hostServer = server;

      final String localIp =
          (bindAddress?.address != null && bindAddress!.address != '0.0.0.0')
              ? bindAddress.address
              : (await _discovery.getLocalWifiIpv4() ?? '127.0.0.1');

      config = config.copyWith(
        role: LanSyncRole.host,
        storeId: storeId,
        hostId: config.deviceId,
        hostName: resolvedName,
        hostIp: localIp,
        hostPort: boundPort,
      );
      await _writeConfig(config);
      _db.configureSyncContext(role: LanSyncRole.host, deviceId: config.deviceId);
      _attachDbWatchers();
      _attachPeersWatcher();

      await _discovery.startBroadcast(
        storeId: storeId,
        hostId: config.deviceId,
        hostName: resolvedName,
        port: boundPort,
      );
      await _foregroundBridge.startHostForeground(
        title: 'Kasira · Kasir Utama Aktif',
        subtitle: 'Menunggu perangkat kasir di Wi-Fi ($localIp:$boundPort)',
      );
      if (_enableWakelock) {
        try {
          await WakelockPlus.enable();
        } on Object {
          // Ignore on test bindings.
        }
      }

      final PairingPayload qr = PairingPayload(
        storeId: storeId,
        hostId: config.deviceId,
        hostName: resolvedName,
        ip: localIp,
        port: boundPort,
        token: server.pairingToken,
        storeKeyBase64: storeKey,
      );

      _emit(
        _snapshot.copyWith(
          config: config,
          status: LanSyncConnectionStatus.hosting,
          pairingPayload: qr,
          clearError: true,
        ),
      );
      return Success<PairingPayload>(qr);
    } on Object catch (error) {
      _emit(
        _snapshot.copyWith(
          status: LanSyncConnectionStatus.error,
          lastError: error.toString(),
        ),
      );
      return ErrorResult<PairingPayload>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<PairingPayload>> refreshPairingQr() async {
    final LanHostServer? server = _hostServer;
    final String? storeKey = _cachedStoreKey;
    if (server == null || storeKey == null || storeKey.isEmpty) {
      return const ErrorResult<PairingPayload>(
        ValidationFailure('Host mode is not active'),
      );
    }

    final String token = server.refreshPairingToken();
    final String ip =
        await _discovery.getLocalWifiIpv4() ?? _snapshot.config.hostIp;
    final LanSyncConfig updatedConfig = _snapshot.config.copyWith(
      hostIp: ip,
      hostPort: server.port,
    );
    await _writeConfig(updatedConfig);

    final PairingPayload qr = PairingPayload(
      storeId: updatedConfig.storeId,
      hostId: updatedConfig.hostId,
      hostName: updatedConfig.hostName,
      ip: ip,
      port: server.port,
      token: token,
      storeKeyBase64: storeKey,
    );
    _emit(
      _snapshot.copyWith(
        config: updatedConfig,
        pairingPayload: qr,
        clearError: true,
      ),
    );
    return Success<PairingPayload>(qr);
  }

  @override
  Future<Result<void>> revokePeer(String deviceId) async {
    try {
      await (_db.update(_db.syncPeers)
            ..where(($SyncPeersTable t) => t.deviceId.equals(deviceId)))
          .write(const SyncPeersCompanion(isRevoked: Value<bool>(true)));
      await _hostServer?.disconnectPeerSocket(deviceId);
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> pairWithQr(
    String rawQr, {
    String deviceName = 'Kasir Pembantu',
  }) async {
    final PairingPayload? pairing = PairingPayload.tryDecodeQr(rawQr);
    if (pairing == null) {
      return const ErrorResult<void>(
        ValidationFailure('QR pairing tidak valid'),
      );
    }

    await _stopHostServices();
    await _stopClientBackgroundServices();

    _emit(
      _snapshot.copyWith(
        status: LanSyncConnectionStatus.connecting,
        clearError: true,
      ),
    );

    try {
      LanSyncConfig config = await _readConfig();
      final String cleanName =
          deviceName.trim().isEmpty ? 'Kasir Pembantu' : deviceName.trim();

      final ({
        String peerToken,
        String hostId,
        String hostName,
        String storeId,
        int currentSeq,
        HostPrinterStatus printer,
      }) paired = await _transport.pair(
        pairing: pairing,
        deviceId: config.deviceId,
        deviceName: cleanName,
      );

      await _secureStorage.writeString(_keyStoreSecret, pairing.storeKeyBase64);
      await _secureStorage.writeString(_keyPeerToken, paired.peerToken);
      _cachedStoreKey = pairing.storeKeyBase64;
      _cachedPeerToken = paired.peerToken;

      // Download full bootstrap snapshot from Host and install atomically.
      final ({Map<String, dynamic> snapshot, HostPrinterStatus printer}) boot =
          await _transport.fetchBootstrap(
        ip: pairing.ip,
        port: pairing.port,
        storeId: paired.storeId,
        storeKeyBase64: pairing.storeKeyBase64,
        deviceId: config.deviceId,
        peerToken: paired.peerToken,
      );

      final int installedSeq =
          await SyncSnapshotCodec.installClientSnapshot(_db, boot.snapshot);

      // Clear any stale outbox rows from previous sessions.
      await _db.delete(_db.syncOutbox).go();

      config = config.copyWith(
        role: LanSyncRole.client,
        deviceName: cleanName,
        storeId: paired.storeId,
        hostId: paired.hostId,
        hostName: paired.hostName,
        hostIp: pairing.ip,
        hostPort: pairing.port,
        lastPulledSeq: installedSeq,
      );
      await _writeConfig(config);
      _db.configureSyncContext(
        role: LanSyncRole.client,
        deviceId: config.deviceId,
      );
      _attachDbWatchers();

      _emit(
        _snapshot.copyWith(
          config: config,
          status: LanSyncConnectionStatus.connected,
          clearPairingPayload: true,
          hostPrinterStatus: boot.printer,
          lastSyncedAt: DateTime.now(),
          clearError: true,
        ),
      );

      _startClientBackgroundServices(config);
      return const Success<void>(null);
    } on LanHttpException catch (error) {
      _emit(
        _snapshot.copyWith(
          status: LanSyncConnectionStatus.error,
          lastError: error.message,
        ),
      );
      return ErrorResult<void>(ValidationFailure(error.message));
    } on Object catch (error) {
      _emit(
        _snapshot.copyWith(
          status: LanSyncConnectionStatus.offline,
          lastError: error.toString(),
        ),
      );
      return ErrorResult<void>(OfflineFailure(error.toString()));
    }
  }

  void _startClientBackgroundServices(LanSyncConfig config) {
    unawaited(_discoverySub?.cancel());
    _discoverySub =
        _discovery.discoverHosts(storeId: config.storeId).listen((host) async {
      if (_isDisposed || _snapshot.role != LanSyncRole.client) return;
      if (host.ip != _snapshot.config.hostIp ||
          host.port != _snapshot.config.hostPort) {
        final LanSyncConfig updated = _snapshot.config.copyWith(
          hostIp: host.ip,
          hostPort: host.port,
          hostName: host.hostName.isNotEmpty
              ? host.hostName
              : _snapshot.config.hostName,
        );
        await _writeConfig(updated);
        _emit(_snapshot.copyWith(config: updated));
        unawaited(_connectClientWebSocket());
        unawaited(syncNow());
      }
    });

    unawaited(_connectClientWebSocket());
  }

  Future<void> _connectClientWebSocket() async {
    if (_isDisposed || _snapshot.role != LanSyncRole.client) return;
    final LanSyncConfig config = _snapshot.config;
    final String? storeKey = _cachedStoreKey;
    final String? peerToken = _cachedPeerToken;
    if (config.hostIp.isEmpty ||
        config.hostPort <= 0 ||
        storeKey == null ||
        peerToken == null) {
      return;
    }

    await _clientWs?.close();
    _clientWs = null;

    try {
      final WebSocket ws = await _transport.connectWebSocket(
        ip: config.hostIp,
        port: config.hostPort,
        deviceId: config.deviceId,
        peerToken: peerToken,
      );
      if (_isDisposed || _snapshot.role != LanSyncRole.client) {
        unawaited(ws.close());
        return;
      }
      _clientWs = ws;
      _emit(
        _snapshot.copyWith(
          status: LanSyncConnectionStatus.connected,
          clearError: true,
        ),
      );

      ws.listen(
        (Object? raw) async {
          if (raw is! String || _isDisposed) return;
          try {
            final Map<String, dynamic> msg =
                await SyncCryptoService.decryptJson(
              raw,
              keyBase64: storeKey,
              aad: 'ws:${config.storeId}',
            );
            if (msg['printer'] is Map) {
              final HostPrinterStatus printer = HostPrinterStatus.fromJson(
                Map<String, dynamic>.from(msg['printer'] as Map),
              );
              _emit(_snapshot.copyWith(hostPrinterStatus: printer));
            }
            final int remoteSeq = (msg['seq'] as num?)?.toInt() ?? 0;
            if (remoteSeq > _snapshot.config.lastPulledSeq) {
              unawaited(syncNow());
            }
          } on Object {
            // Ignore malformed frame.
          }
        },
        onDone: () {
          if (_clientWs == ws) {
            _clientWs = null;
          }
          _scheduleClientReconnect();
        },
        onError: (_) {
          if (_clientWs == ws) {
            _clientWs = null;
          }
          _scheduleClientReconnect();
        },
        cancelOnError: true,
      );
    } on Object {
      _emit(_snapshot.copyWith(status: LanSyncConnectionStatus.offline));
      _scheduleClientReconnect();
    }
  }

  void _scheduleClientReconnect() {
    if (_isDisposed || _snapshot.role != LanSyncRole.client) return;
    if (_snapshot.status != LanSyncConnectionStatus.error) {
      _emit(_snapshot.copyWith(status: LanSyncConnectionStatus.offline));
    }
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (_isDisposed || _snapshot.role != LanSyncRole.client) return;
      unawaited(_connectClientWebSocket());
      unawaited(syncNow());
    });
  }

  @override
  Future<Result<void>> syncNow() async {
    if (_snapshot.role == LanSyncRole.host) {
      await _hostServer?.broadcastTick();
      return const Success<void>(null);
    }
    if (_snapshot.role != LanSyncRole.client) {
      return const Success<void>(null);
    }
    if (_isSyncing) return const Success<void>(null);

    final LanSyncConfig config = _snapshot.config;
    final String? storeKey = _cachedStoreKey;
    final String? peerToken = _cachedPeerToken;
    if (config.hostIp.isEmpty || storeKey == null || peerToken == null) {
      return const ErrorResult<void>(OfflineFailure('Not paired with Host'));
    }

    _isSyncing = true;
    _emit(_snapshot.copyWith(status: LanSyncConnectionStatus.syncing));

    try {
      HostPrinterStatus latestPrinter = _snapshot.hostPrinterStatus;

      // 1. Push all pending local outbox operations in batches of 100.
      while (true) {
        final List<SyncOutboxRow> pending = await (_db.select(_db.syncOutbox)
              ..where(($SyncOutboxTable t) => t.ackedAt.isNull())
              ..orderBy(<OrderingTerm Function($SyncOutboxTable)>[
                ($SyncOutboxTable t) => OrderingTerm.asc(t.id),
              ])
              ..limit(100))
            .get();
        if (pending.isEmpty) break;

        final List<SyncOp> batch = pending
            .map(
              (SyncOutboxRow r) => SyncOp(
                opId: r.opId,
                opType: SyncOpType.fromWire(r.opType)!,
                entitySyncId: r.entitySyncId,
                originDeviceId: r.originDeviceId,
                hlc: r.hlc,
                payload: Map<String, dynamic>.from(
                  jsonDecode(r.payloadJson) as Map<dynamic, dynamic>,
                ),
              ),
            )
            .toList(growable: false);

        final res = await _transport.pushOps(
          ip: config.hostIp,
          port: config.hostPort,
          storeId: config.storeId,
          storeKeyBase64: storeKey,
          deviceId: config.deviceId,
          peerToken: peerToken,
          ops: batch,
        );
        latestPrinter = res.printer;

        final String nowIso = DateTime.now().toUtc().toIso8601String();
        final List<String> doneIds = <String>[
          ...res.ackedOpIds,
          ...res.rejectedOpIds,
        ];
        if (doneIds.isNotEmpty) {
          await (_db.update(_db.syncOutbox)
                ..where(($SyncOutboxTable t) => t.opId.isIn(doneIds)))
              .write(SyncOutboxCompanion(ackedAt: Value<String?>(nowIso)));
        }
        if (pending.length < 100) break;
      }

      // 2. Pull all new Host journal entries since `lastPulledSeq`.
      int cursor = _snapshot.config.lastPulledSeq;
      while (true) {
        try {
          final pull = await _transport.pullOps(
            ip: config.hostIp,
            port: config.hostPort,
            storeId: config.storeId,
            storeKeyBase64: storeKey,
            deviceId: config.deviceId,
            peerToken: peerToken,
            since: cursor,
          );
          latestPrinter = pull.printer;
          if (pull.ops.isNotEmpty) {
            final int appliedSeq = await _applier.applyPulledOps(pull.ops);
            if (appliedSeq > cursor) {
              cursor = appliedSeq;
            }
          }
          if (pull.nextSeq > cursor) {
            cursor = pull.nextSeq;
          }
          if (!pull.hasMore) break;
        } on LanHttpException catch (httpErr) {
          if (httpErr.statusCode == HttpStatus.gone) {
            // Host journal compacted past our cursor -> safe re-bootstrap.
            final boot = await _transport.fetchBootstrap(
              ip: config.hostIp,
              port: config.hostPort,
              storeId: config.storeId,
              storeKeyBase64: storeKey,
              deviceId: config.deviceId,
              peerToken: peerToken,
            );
            latestPrinter = boot.printer;
            cursor =
                await SyncSnapshotCodec.installClientSnapshot(_db, boot.snapshot);
            break;
          }
          rethrow;
        }
      }

      final LanSyncConfig updatedConfig =
          _snapshot.config.copyWith(lastPulledSeq: cursor);
      await _writeConfig(updatedConfig);

      _emit(
        _snapshot.copyWith(
          config: updatedConfig,
          status: LanSyncConnectionStatus.connected,
          hostPrinterStatus: latestPrinter,
          lastSyncedAt: DateTime.now(),
          clearError: true,
        ),
      );

      if (_clientWs == null) {
        unawaited(_connectClientWebSocket());
      }
      return const Success<void>(null);
    } on LanHttpException catch (httpErr) {
      if (httpErr.statusCode == HttpStatus.forbidden ||
          httpErr.statusCode == HttpStatus.unauthorized) {
        _emit(
          _snapshot.copyWith(
            status: LanSyncConnectionStatus.error,
            lastError: 'Akses perangkat dicabut oleh Kasir Utama',
          ),
        );
        return const ErrorResult<void>(
          ValidationFailure('Akses perangkat dicabut oleh Kasir Utama'),
        );
      }
      _emit(
        _snapshot.copyWith(
          status: LanSyncConnectionStatus.offline,
          lastError: httpErr.message,
        ),
      );
      return ErrorResult<void>(OfflineFailure(httpErr.message));
    } on Object catch (error) {
      _emit(
        _snapshot.copyWith(
          status: LanSyncConnectionStatus.offline,
          lastError: error.toString(),
        ),
      );
      return ErrorResult<void>(OfflineFailure(error.toString()));
    } finally {
      _isSyncing = false;
    }
  }

  @override
  Future<void> switchToStandalone() async {
    await _stopHostServices();
    await _stopClientBackgroundServices();

    final LanSyncConfig current = await _readConfig();
    final LanSyncConfig standalone = current.copyWith(
      role: LanSyncRole.standalone,
      lastPulledSeq: 0,
    );
    await _writeConfig(standalone);
    _db.configureSyncContext(
      role: LanSyncRole.standalone,
      deviceId: standalone.deviceId,
    );

    _emit(
      LanSyncRuntimeSnapshot(
        config: standalone,
        status: LanSyncConnectionStatus.idle,
      ),
    );
  }

  @override
  Future<void> openBatteryOptimizationSettings() {
    return _foregroundBridge.openBatteryOptimizationSettings();
  }

  @override
  void updateHostPrinterStatus(HostPrinterStatus status) {
    _localPrinterStatus = status;
    if (_snapshot.role == LanSyncRole.host) {
      _emit(_snapshot.copyWith(hostPrinterStatus: status));
      unawaited(_hostServer?.broadcastTick());
    }
  }

  Future<Result<void>> _executeHostPrintJob({
    required String kind,
    required Map<String, dynamic> payload,
    required StoreProfile store,
  }) async {
    switch (kind) {
      case 'sale':
        final List<ReceiptLineItem> items =
            ((payload['items'] as List<dynamic>?) ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .map(
                  (Map<String, dynamic> i) => ReceiptLineItem(
                    productId: '${i['productId'] ?? ''}',
                    name: '${i['name'] ?? ''}',
                    price: (i['price'] as num?)?.toInt() ?? 0,
                    qty: (i['qty'] as num?)?.toInt() ?? 1,
                  ),
                )
                .toList(growable: false);
        final ReceiptData receipt = ReceiptData(
          transactionId: (payload['transactionId'] as num?)?.toInt() ?? 0,
          createdAt: DateTime.tryParse('${payload['createdAt'] ?? ''}') ??
              DateTime.now(),
          total: (payload['total'] as num?)?.toInt() ?? 0,
          payment: (payload['payment'] as num?)?.toInt() ?? 0,
          change: (payload['change'] as num?)?.toInt() ?? 0,
          paymentType:
              PaymentMethodType.fromString('${payload['paymentType'] ?? 'cash'}'),
          items: items,
          customerName: payload['customerName'] as String?,
        );
        return _printerRepository.printTransactionReceipt(
          receipt: receipt,
          store: store,
        );
      case 'debt_payment':
        final DebtPaymentReceiptData payment = DebtPaymentReceiptData(
          paymentId: (payload['paymentId'] as num?)?.toInt() ?? 0,
          customerName: '${payload['customerName'] ?? ''}',
          amount: (payload['amount'] as num?)?.toInt() ?? 0,
          createdAt: DateTime.tryParse('${payload['createdAt'] ?? ''}') ??
              DateTime.now(),
          note: '${payload['note'] ?? ''}',
          remainingDebt: (payload['remainingDebt'] as num?)?.toInt(),
          transactionId: (payload['transactionId'] as num?)?.toInt(),
        );
        return _printerRepository.printDebtPaymentReceipt(
          payment: payment,
          store: store,
        );
      case 'closing':
        final ClosingReportData report = ClosingReportData(
          periodLabel: '${payload['periodLabel'] ?? ''}',
          generatedAt: DateTime.tryParse('${payload['generatedAt'] ?? ''}') ??
              DateTime.now(),
          totalRevenue: (payload['totalRevenue'] as num?)?.toInt() ?? 0,
          cashRevenue: (payload['cashRevenue'] as num?)?.toInt() ?? 0,
          cashCount: (payload['cashCount'] as num?)?.toInt() ?? 0,
          qrisRevenue: (payload['qrisRevenue'] as num?)?.toInt() ?? 0,
          qrisCount: (payload['qrisCount'] as num?)?.toInt() ?? 0,
          debtPaymentsCollected:
              (payload['debtPaymentsCollected'] as num?)?.toInt() ?? 0,
          debtSalesTotal: (payload['debtSalesTotal'] as num?)?.toInt() ?? 0,
          debtCount: (payload['debtCount'] as num?)?.toInt() ?? 0,
          remainingDebt: (payload['remainingDebt'] as num?)?.toInt() ?? 0,
          transactionCount: (payload['transactionCount'] as num?)?.toInt() ?? 0,
          bestSeller: payload['bestSeller'] as String?,
          actualCashCounted: (payload['actualCashCounted'] as num?)?.toInt(),
        );
        return _printerRepository.printClosingReport(
          report: report,
          store: store,
        );
      default:
        return ErrorResult<void>(PrinterFailure('Unknown print job: $kind'));
    }
  }

  Future<Result<void>> _relayPrintToHost({
    required String kind,
    required Map<String, dynamic> payload,
    required StoreProfile store,
  }) async {
    final LanSyncConfig config = _snapshot.config;
    final String? storeKey = _cachedStoreKey;
    final String? peerToken = _cachedPeerToken;
    if (config.role != LanSyncRole.client ||
        config.hostIp.isEmpty ||
        storeKey == null ||
        peerToken == null) {
      return const ErrorResult<void>(
        PrinterFailure('Tidak terhubung ke printer Kasir Utama'),
      );
    }

    try {
      await _transport.sendPrintJob(
        ip: config.hostIp,
        port: config.hostPort,
        storeId: config.storeId,
        storeKeyBase64: storeKey,
        deviceId: config.deviceId,
        peerToken: peerToken,
        jobId: SyncIdGenerator.newId(),
        kind: kind,
        payload: payload,
        store: store,
      );
      return const Success<void>(null);
    } on LanHttpException catch (error) {
      return ErrorResult<void>(PrinterFailure(error.message));
    } on Object catch (error) {
      return ErrorResult<void>(PrinterFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> printTransactionViaHost({
    required ReceiptData receipt,
    required StoreProfile store,
  }) {
    return _relayPrintToHost(
      kind: 'sale',
      store: store,
      payload: <String, dynamic>{
        'transactionId': receipt.transactionId,
        'createdAt': receipt.createdAt.toUtc().toIso8601String(),
        'total': receipt.total,
        'payment': receipt.payment,
        'change': receipt.change,
        'paymentType': receipt.paymentType.name,
        'customerName': receipt.customerName,
        'items': receipt.items
            .map(
              (ReceiptLineItem i) => <String, dynamic>{
                'productId': i.productId,
                'name': i.name,
                'price': i.price,
                'qty': i.qty,
              },
            )
            .toList(growable: false),
      },
    );
  }

  @override
  Future<Result<void>> printDebtPaymentViaHost({
    required DebtPaymentReceiptData payment,
    required StoreProfile store,
  }) {
    return _relayPrintToHost(
      kind: 'debt_payment',
      store: store,
      payload: <String, dynamic>{
        'paymentId': payment.paymentId,
        'customerName': payment.customerName,
        'amount': payment.amount,
        'createdAt': payment.createdAt.toUtc().toIso8601String(),
        'note': payment.note,
        'remainingDebt': payment.remainingDebt,
        'transactionId': payment.transactionId,
      },
    );
  }

  @override
  Future<Result<void>> printClosingReportViaHost({
    required ClosingReportData report,
    required StoreProfile store,
  }) {
    return _relayPrintToHost(
      kind: 'closing',
      store: store,
      payload: <String, dynamic>{
        'periodLabel': report.periodLabel,
        'generatedAt': report.generatedAt.toUtc().toIso8601String(),
        'totalRevenue': report.totalRevenue,
        'cashRevenue': report.cashRevenue,
        'cashCount': report.cashCount,
        'qrisRevenue': report.qrisRevenue,
        'qrisCount': report.qrisCount,
        'debtPaymentsCollected': report.debtPaymentsCollected,
        'debtSalesTotal': report.debtSalesTotal,
        'debtCount': report.debtCount,
        'remainingDebt': report.remainingDebt,
        'transactionCount': report.transactionCount,
        'bestSeller': report.bestSeller,
        'actualCashCounted': report.actualCashCounted,
      },
    );
  }

  Future<void> _stopHostServices() async {
    await _peersSub?.cancel();
    _peersSub = null;
    await _discovery.stopBroadcast();
    await _hostServer?.stop();
    _hostServer = null;
    await _foregroundBridge.stopHostForeground();
    if (_enableWakelock) {
      try {
        await WakelockPlus.disable();
      } on Object {
        // Ignore on test bindings.
      }
    }
  }

  Future<void> _stopClientBackgroundServices() async {
    _autoSyncDebounce?.cancel();
    _autoSyncDebounce = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _discoverySub?.cancel();
    _discoverySub = null;
    await _discovery.stopDiscovery();
    await _clientWs?.close();
    _clientWs = null;
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    await _localActivitySub?.cancel();
    await _outboxCountSub?.cancel();
    await _stopHostServices();
    await _stopClientBackgroundServices();
    await _snapshotController.close();
  }
}
