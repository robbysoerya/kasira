import 'dart:async';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';
import 'package:network_info_plus/network_info_plus.dart';

class DiscoveredLanHost {
  const DiscoveredLanHost({
    required this.storeId,
    required this.hostId,
    required this.hostName,
    required this.ip,
    required this.port,
  });

  final String storeId;
  final String hostId;
  final String hostName;
  final String ip;
  final int port;
}

abstract interface class LanDiscoveryService {
  Future<String?> getLocalWifiIpv4();
  Future<void> startBroadcast({
    required String storeId,
    required String hostId,
    required String hostName,
    required int port,
  });
  Future<void> stopBroadcast();
  Stream<DiscoveredLanHost> discoverHosts({required String storeId});
  Future<void> stopDiscovery();
}

/// Local Wi-Fi mDNS/NSD broadcaster & resolver (`_poskasir._tcp`) using
/// `bonsoir` + `network_info_plus` (100% GMS & HMS compatible).
class BonsoirLanDiscoveryService implements LanDiscoveryService {
  BonsoirLanDiscoveryService({NetworkInfo? networkInfo})
      : _networkInfo = networkInfo ?? NetworkInfo();

  static const String serviceType = '_poskasir._tcp';

  final NetworkInfo _networkInfo;
  BonsoirBroadcast? _broadcast;
  BonsoirDiscovery? _discovery;
  StreamController<DiscoveredLanHost>? _discoveryController;

  @override
  Future<String?> getLocalWifiIpv4() async {
    try {
      final String? wifiIp = await _networkInfo.getWifiIP();
      if (wifiIp != null && wifiIp.isNotEmpty && wifiIp != '0.0.0.0') {
        return wifiIp;
      }
    } on Object {
      // Fall through to NetworkInterface enumeration (works on hotspots too).
    }

    try {
      final List<NetworkInterface> interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final NetworkInterface iface in interfaces) {
        for (final InternetAddress addr in iface.addresses) {
          final String ip = addr.address;
          if (!addr.isLoopback &&
              (ip.startsWith('192.168.') ||
                  ip.startsWith('10.') ||
                  ip.startsWith('172.'))) {
            return ip;
          }
        }
      }
      for (final NetworkInterface iface in interfaces) {
        if (iface.addresses.isNotEmpty) {
          return iface.addresses.first.address;
        }
      }
    } on Object {
      return null;
    }
    return null;
  }

  @override
  Future<void> startBroadcast({
    required String storeId,
    required String hostId,
    required String hostName,
    required int port,
  }) async {
    await stopBroadcast();
    try {
      final BonsoirService service = BonsoirService(
        name: 'POSKasir-${hostId.substring(0, hostId.length.clamp(0, 6))}',
        type: serviceType,
        port: port,
        attributes: <String, String>{
          's': storeId,
          'h': hostId,
          'n': hostName,
          'v': '1',
        },
      );
      final BonsoirBroadcast broadcast = BonsoirBroadcast(service: service);
      await broadcast.initialize();
      await broadcast.start();
      _broadcast = broadcast;
    } on Object {
      // mDNS broadcast is best-effort; QR IP pairing still works directly.
    }
  }

  @override
  Future<void> stopBroadcast() async {
    final BonsoirBroadcast? active = _broadcast;
    _broadcast = null;
    if (active != null) {
      try {
        await active.stop();
      } on Object {
        // Ignore teardown errors.
      }
    }
  }

  String? _pickIpv4(BonsoirService svc) {
    for (final String addr in svc.hostAddresses) {
      if (addr.contains('.') && !addr.startsWith('127.')) {
        return addr;
      }
    }
    if (svc.hostAddresses.isNotEmpty) return svc.hostAddresses.first;
    return svc.hostname;
  }

  @override
  Stream<DiscoveredLanHost> discoverHosts({required String storeId}) {
    unawaited(_discoveryController?.close());
    // ignore: close_sinks
    final StreamController<DiscoveredLanHost> controller =
        StreamController<DiscoveredLanHost>.broadcast();
    _discoveryController = controller;

    unawaited(() async {
      await _stopBonsoirDiscoveryOnly();
      try {
        final BonsoirDiscovery discovery =
            BonsoirDiscovery(type: serviceType);
        await discovery.initialize();
        _discovery = discovery;

        discovery.eventStream?.listen(
          (BonsoirDiscoveryEvent event) {
            if (event is BonsoirDiscoveryServiceFoundEvent) {
              event.service.resolve(discovery.serviceResolver);
            } else if (event is BonsoirDiscoveryServiceResolvedEvent) {
              final BonsoirService svc = event.service;
              final Map<String, String> attrs = svc.attributes;
              final String? resolvedIp = _pickIpv4(svc);
              if (attrs['s'] == storeId &&
                  resolvedIp != null &&
                  resolvedIp.isNotEmpty) {
                if (!controller.isClosed) {
                  controller.add(
                    DiscoveredLanHost(
                      storeId: storeId,
                      hostId: attrs['h'] ?? '',
                      hostName: attrs['n'] ?? svc.name,
                      ip: resolvedIp,
                      port: svc.port,
                    ),
                  );
                }
              }
            }
          },
          onError: (_) {},
        );
        await discovery.start();
      } on Object {
        // Discovery unsupported in test / restricted environments.
      }
    }());

    return controller.stream;
  }

  Future<void> _stopBonsoirDiscoveryOnly() async {
    final BonsoirDiscovery? active = _discovery;
    _discovery = null;
    if (active != null) {
      try {
        await active.stop();
      } on Object {
        // Ignore teardown errors.
      }
    }
  }

  @override
  Future<void> stopDiscovery() async {
    await _stopBonsoirDiscoveryOnly();
    final StreamController<DiscoveredLanHost>? ctrl = _discoveryController;
    _discoveryController = null;
    if (ctrl != null && !ctrl.isClosed) {
      await ctrl.close();
    }
  }
}
