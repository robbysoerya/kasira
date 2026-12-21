import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Authenticated AES-256-GCM envelope encryption for all LAN Sync HTTP bodies
/// and WebSocket frames.
///
/// Key exchange happens out-of-band via the Host's Pairing QR code, preventing
/// anyone else on a shared store Wi-Fi from reading or tampering with POS data.
/// Heavy compressed/large payloads (e.g. bootstrap snapshots) automatically
/// offload JSON encoding, gzip, and AES-GCM work to a background isolate so
/// the UI stays responsive on both Host and Client.
abstract final class SyncCryptoService {
  static final AesGcm _aesGcm = AesGcm.with256bits();
  static const int _isolateThresholdBytes = 16 * 1024;

  static String generateStoreKeyBase64() {
    final Random rng = Random.secure();
    final Uint8List bytes =
        Uint8List.fromList(List<int>.generate(32, (_) => rng.nextInt(256)));
    return base64UrlEncode(bytes);
  }

  static String generatePairingToken() {
    final Random rng = Random.secure();
    final int code = 100000 + rng.nextInt(900000);
    return code.toString();
  }

  static String generatePeerToken() {
    final Random rng = Random.secure();
    final Uint8List bytes =
        Uint8List.fromList(List<int>.generate(24, (_) => rng.nextInt(256)));
    return base64UrlEncode(bytes);
  }

  static Future<String> encryptJson(
    Map<String, dynamic> payload, {
    required String keyBase64,
    required String aad,
    bool compress = false,
  }) async {
    if (compress) {
      return Isolate.run<String>(
        () => _encryptJsonCore(
          payload,
          keyBase64: keyBase64,
          aad: aad,
          compress: true,
        ),
      );
    }
    return _encryptJsonCore(
      payload,
      keyBase64: keyBase64,
      aad: aad,
      compress: false,
    );
  }

  static Future<Map<String, dynamic>> decryptJson(
    String envelopeText, {
    required String keyBase64,
    required String aad,
  }) async {
    if (envelopeText.length >= _isolateThresholdBytes ||
        envelopeText.contains('"z":true')) {
      return Isolate.run<Map<String, dynamic>>(
        () => _decryptJsonCore(
          envelopeText,
          keyBase64: keyBase64,
          aad: aad,
        ),
      );
    }
    return _decryptJsonCore(
      envelopeText,
      keyBase64: keyBase64,
      aad: aad,
    );
  }

  static Future<String> _encryptJsonCore(
    Map<String, dynamic> payload, {
    required String keyBase64,
    required String aad,
    required bool compress,
  }) async {
    final List<int> rawBytes = utf8.encode(jsonEncode(payload));
    final List<int> plainBytes = compress ? gzip.encode(rawBytes) : rawBytes;

    final SecretKey key = SecretKey(base64Url.decode(keyBase64));
    final List<int> nonce = _aesGcm.newNonce();
    final SecretBox box = await _aesGcm.encrypt(
      plainBytes,
      secretKey: key,
      nonce: nonce,
      aad: utf8.encode(aad),
    );

    return jsonEncode(<String, dynamic>{
      'n': base64UrlEncode(box.nonce),
      'c': base64UrlEncode(box.cipherText),
      'm': base64UrlEncode(box.mac.bytes),
      if (compress) 'z': true,
    });
  }

  static Future<Map<String, dynamic>> _decryptJsonCore(
    String envelopeText, {
    required String keyBase64,
    required String aad,
  }) async {
    final Object? decoded = jsonDecode(envelopeText);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid encrypted envelope');
    }

    final List<int> nonce = base64Url.decode('${decoded['n'] ?? ''}');
    final List<int> cipherText = base64Url.decode('${decoded['c'] ?? ''}');
    final List<int> macBytes = base64Url.decode('${decoded['m'] ?? ''}');
    final bool compressed = (decoded['z'] as bool?) ?? false;

    final SecretKey key = SecretKey(base64Url.decode(keyBase64));
    final SecretBox box = SecretBox(
      cipherText,
      nonce: nonce,
      mac: Mac(macBytes),
    );

    final List<int> decrypted = await _aesGcm.decrypt(
      box,
      secretKey: key,
      aad: utf8.encode(aad),
    );
    final List<int> jsonBytes =
        compressed ? gzip.decode(decrypted) : decrypted;
    final Object? payload = jsonDecode(utf8.decode(jsonBytes));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Decrypted payload is not a JSON object');
    }
    return payload;
  }
}
