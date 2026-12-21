import 'dart:convert';

import 'package:equatable/equatable.dart';

import '../../../printer/domain/entities/printer_device.dart';

/// Operating role of this device in Multi-Cashier LAN Sync.
enum LanSyncRole {
  standalone,
  host,
  client;

  static LanSyncRole fromString(String? raw) {
    return switch (raw) {
      'host' => LanSyncRole.host,
      'client' => LanSyncRole.client,
      _ => LanSyncRole.standalone,
    };
  }
}

/// Live connection/sync status surfaced in Settings & Cashier status pill.
enum LanSyncConnectionStatus {
  idle,
  hosting,
  searching,
  connecting,
  connected,
  syncing,
  offline,
  error,
}

/// Immutable domain operation types synced over LAN.
enum SyncOpType {
  categoryUpsert,
  categoryDelete,
  productUpsert,
  productDelete,
  stockDelta,
  customerUpsert,
  customerDelete,
  saleBundle,
  voidTxn,
  debtPayment;

  static SyncOpType? fromWire(String raw) {
    for (final SyncOpType value in SyncOpType.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  /// Enforces **Mode Kasir Saja**: Clients may only push sales, new customers
  /// for debt checkout, and debt payments. Host exclusively owns catalog,
  /// manual stock opname, voids, and customer edits/deletes.
  bool get allowedFromClient {
    return switch (this) {
      SyncOpType.saleBundle ||
      SyncOpType.debtPayment ||
      SyncOpType.customerUpsert =>
        true,
      SyncOpType.categoryUpsert ||
      SyncOpType.categoryDelete ||
      SyncOpType.productUpsert ||
      SyncOpType.productDelete ||
      SyncOpType.stockDelta ||
      SyncOpType.customerDelete ||
      SyncOpType.voidTxn =>
        false,
    };
  }
}

class SyncOp extends Equatable {
  const SyncOp({
    required this.opId,
    required this.opType,
    required this.entitySyncId,
    required this.originDeviceId,
    required this.hlc,
    required this.payload,
    this.seq,
  });

  factory SyncOp.fromJson(Map<String, dynamic> json) {
    final SyncOpType? type = SyncOpType.fromWire('${json['opType'] ?? ''}');
    if (type == null) {
      throw FormatException('Unknown sync opType: ${json['opType']}');
    }
    return SyncOp(
      seq: (json['seq'] as num?)?.toInt(),
      opId: '${json['opId'] ?? ''}',
      opType: type,
      entitySyncId: '${json['entitySyncId'] ?? ''}',
      originDeviceId: '${json['originDeviceId'] ?? ''}',
      hlc: '${json['hlc'] ?? ''}',
      payload: Map<String, dynamic>.from(
        (json['payload'] as Map<dynamic, dynamic>?) ?? const <String, dynamic>{},
      ),
    );
  }

  final int? seq;
  final String opId;
  final SyncOpType opType;
  final String entitySyncId;
  final String originDeviceId;
  final String hlc;
  final Map<String, dynamic> payload;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (seq != null) 'seq': seq,
      'opId': opId,
      'opType': opType.name,
      'entitySyncId': entitySyncId,
      'originDeviceId': originDeviceId,
      'hlc': hlc,
      'payload': payload,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        seq,
        opId,
        opType,
        entitySyncId,
        originDeviceId,
        hlc,
        jsonEncode(payload),
      ];
}

class SyncPeerInfo extends Equatable {
  const SyncPeerInfo({
    required this.deviceId,
    required this.deviceName,
    required this.pairedAt,
    this.lastSeenAt,
    this.lastPulledSeq = 0,
    this.isRevoked = false,
  });

  final String deviceId;
  final String deviceName;
  final DateTime pairedAt;
  final DateTime? lastSeenAt;
  final int lastPulledSeq;
  final bool isRevoked;

  @override
  List<Object?> get props => <Object?>[
        deviceId,
        deviceName,
        pairedAt,
        lastSeenAt,
        lastPulledSeq,
        isRevoked,
      ];
}

/// QR payload rendered by the Host and scanned by a Client to pair securely.
class PairingPayload extends Equatable {
  const PairingPayload({
    required this.storeId,
    required this.hostId,
    required this.hostName,
    required this.ip,
    required this.port,
    required this.token,
    required this.storeKeyBase64,
    this.version = 1,
  });

  final int version;
  final String storeId;
  final String hostId;
  final String hostName;
  final String ip;
  final int port;
  final String token;
  final String storeKeyBase64;

  static const String qrPrefix = 'POSLAN1:';

  String encodeQr() {
    return '$qrPrefix${jsonEncode(<String, dynamic>{
      'v': version,
      's': storeId,
      'h': hostId,
      'n': hostName,
      'i': ip,
      'p': port,
      't': token,
      'k': storeKeyBase64,
    })}';
  }

  static PairingPayload? tryDecodeQr(String raw) {
    final String trimmed = raw.trim();
    if (!trimmed.startsWith(qrPrefix)) return null;
    try {
      final Object? decoded = jsonDecode(trimmed.substring(qrPrefix.length));
      if (decoded is! Map<String, dynamic>) return null;
      final String storeId = '${decoded['s'] ?? ''}'.trim();
      final String hostId = '${decoded['h'] ?? ''}'.trim();
      final String hostName = '${decoded['n'] ?? ''}'.trim();
      final String ip = '${decoded['i'] ?? ''}'.trim();
      final int port = (decoded['p'] as num?)?.toInt() ?? 0;
      final String token = '${decoded['t'] ?? ''}'.trim();
      final String key = '${decoded['k'] ?? ''}'.trim();
      if (storeId.isEmpty ||
          hostId.isEmpty ||
          ip.isEmpty ||
          port <= 0 ||
          token.isEmpty ||
          key.isEmpty) {
        return null;
      }
      return PairingPayload(
        version: (decoded['v'] as num?)?.toInt() ?? 1,
        storeId: storeId,
        hostId: hostId,
        hostName: hostName.isEmpty ? 'Kasir Utama' : hostName,
        ip: ip,
        port: port,
        token: token,
        storeKeyBase64: key,
      );
    } on Object {
      return null;
    }
  }

  @override
  List<Object?> get props => <Object?>[
        version,
        storeId,
        hostId,
        hostName,
        ip,
        port,
        token,
        storeKeyBase64,
      ];
}

class HostPrinterStatus extends Equatable {
  const HostPrinterStatus({
    this.isConnected = false,
    this.printerName,
    this.paperWidth = PrinterPaperWidth.mm58,
  });

  factory HostPrinterStatus.fromJson(Map<String, dynamic> json) {
    return HostPrinterStatus(
      isConnected: (json['isConnected'] as bool?) ?? false,
      printerName: json['printerName'] as String?,
      paperWidth: PrinterPaperWidth.fromString(json['paperWidth'] as String?),
    );
  }

  final bool isConnected;
  final String? printerName;
  final PrinterPaperWidth paperWidth;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'isConnected': isConnected,
        'printerName': printerName,
        'paperWidth': paperWidth.name,
      };

  @override
  List<Object?> get props => <Object?>[isConnected, printerName, paperWidth];
}

/// Saved client pairing configuration persisted locally (secret key lives in
/// `FlutterSecureStorage`).
class LanSyncConfig extends Equatable {
  const LanSyncConfig({
    this.role = LanSyncRole.standalone,
    this.deviceId = '',
    this.deviceName = '',
    this.storeId = '',
    this.hostId = '',
    this.hostName = '',
    this.hostIp = '',
    this.hostPort = 8765,
    this.lastPulledSeq = 0,
  });

  final LanSyncRole role;
  final String deviceId;
  final String deviceName;
  final String storeId;
  final String hostId;
  final String hostName;
  final String hostIp;
  final int hostPort;
  final int lastPulledSeq;

  bool get isClientReadOnly => role == LanSyncRole.client;

  LanSyncConfig copyWith({
    LanSyncRole? role,
    String? deviceId,
    String? deviceName,
    String? storeId,
    String? hostId,
    String? hostName,
    String? hostIp,
    int? hostPort,
    int? lastPulledSeq,
  }) {
    return LanSyncConfig(
      role: role ?? this.role,
      deviceId: deviceId ?? this.deviceId,
      deviceName: deviceName ?? this.deviceName,
      storeId: storeId ?? this.storeId,
      hostId: hostId ?? this.hostId,
      hostName: hostName ?? this.hostName,
      hostIp: hostIp ?? this.hostIp,
      hostPort: hostPort ?? this.hostPort,
      lastPulledSeq: lastPulledSeq ?? this.lastPulledSeq,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        role,
        deviceId,
        deviceName,
        storeId,
        hostId,
        hostName,
        hostIp,
        hostPort,
        lastPulledSeq,
      ];
}
