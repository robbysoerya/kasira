import 'dart:convert';
import 'dart:typed_data';

import 'package:googleapis/drive/v3.dart' as gdrive;
import 'package:http/http.dart' as http;

import '../../../../core/network/authenticated_http_client.dart';
import '../../domain/entities/cloud_backup_item.dart';

abstract interface class CloudBackupDataSource {
  Future<CloudBackupItem> uploadBackup({
    required String accessToken,
    required String fileName,
    required Uint8List bytes,
  });

  Future<List<CloudBackupItem>> listBackups({required String accessToken});

  Future<Uint8List> downloadBackup({
    required String accessToken,
    required String fileId,
  });
}

/// Google Drive hidden `appDataFolder` datasource powered by official `googleapis`.
class GoogleDriveBackupDataSource implements CloudBackupDataSource {
  @override
  Future<CloudBackupItem> uploadBackup({
    required String accessToken,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final AuthenticatedHttpClient client = AuthenticatedHttpClient(
      <String, String>{'Authorization': 'Bearer $accessToken'},
    );
    try {
      final gdrive.DriveApi driveApi = gdrive.DriveApi(client);
      final gdrive.File metadata = gdrive.File(
        name: fileName,
        parents: <String>['appDataFolder'],
        mimeType: 'application/gzip',
      );
      final gdrive.Media media = gdrive.Media(
        Stream<List<int>>.value(bytes),
        bytes.length,
        contentType: 'application/gzip',
      );
      final gdrive.File created = await driveApi.files.create(
        metadata,
        uploadMedia: media,
        $fields: 'id,name,createdTime,size',
      );

      return CloudBackupItem(
        id: created.id ?? '',
        fileName: created.name ?? fileName,
        createdAt: created.createdTime ?? DateTime.now().toUtc(),
        sizeBytes: int.tryParse(created.size ?? '') ?? bytes.length,
      );
    } finally {
      client.close();
    }
  }

  @override
  Future<List<CloudBackupItem>> listBackups({
    required String accessToken,
  }) async {
    final AuthenticatedHttpClient client = AuthenticatedHttpClient(
      <String, String>{'Authorization': 'Bearer $accessToken'},
    );
    try {
      final gdrive.DriveApi driveApi = gdrive.DriveApi(client);
      final gdrive.FileList list = await driveApi.files.list(
        spaces: 'appDataFolder',
        orderBy: 'createdTime desc',
        pageSize: 20,
        $fields: 'files(id,name,createdTime,size)',
      );
      final List<gdrive.File> files = list.files ?? <gdrive.File>[];
      return files
          .where((gdrive.File f) => f.id != null)
          .map(
            (gdrive.File f) => CloudBackupItem(
              id: f.id!,
              fileName: f.name ?? 'backup.json.gz',
              createdAt: f.createdTime ?? DateTime.now().toUtc(),
              sizeBytes: int.tryParse(f.size ?? ''),
            ),
          )
          .toList(growable: false);
    } finally {
      client.close();
    }
  }

  @override
  Future<Uint8List> downloadBackup({
    required String accessToken,
    required String fileId,
  }) async {
    final AuthenticatedHttpClient client = AuthenticatedHttpClient(
      <String, String>{'Authorization': 'Bearer $accessToken'},
    );
    try {
      final gdrive.DriveApi driveApi = gdrive.DriveApi(client);
      final Object response = await driveApi.files.get(
        fileId,
        downloadOptions: gdrive.DownloadOptions.fullMedia,
      );
      if (response is! gdrive.Media) {
        throw const FormatException('Unexpected Google Drive media response');
      }
      final BytesBuilder builder = BytesBuilder(copy: false);
      await for (final List<int> chunk in response.stream) {
        builder.add(chunk);
      }
      return builder.takeBytes();
    } finally {
      client.close();
    }
  }
}

/// Huawei Drive hidden `applicationData` datasource using HMS OAuth token.
class HuaweiDriveBackupDataSource implements CloudBackupDataSource {
  HuaweiDriveBackupDataSource({required this.appId});

  static const String _baseUrl = 'https://drive.cloud.huawei.com/rest/v1';

  final String appId;

  Map<String, String> _headers(String accessToken) {
    return <String, String>{
      'Authorization': 'Bearer $accessToken',
      if (appId.isNotEmpty) 'x-client-id': appId,
    };
  }

  @override
  Future<CloudBackupItem> uploadBackup({
    required String accessToken,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final Uri uri = Uri.parse('$_baseUrl/files?uploadType=multipart');
    final http.MultipartRequest request = http.MultipartRequest('POST', uri)
      ..headers.addAll(_headers(accessToken))
      ..files.add(
        http.MultipartFile.fromString(
          'metadata',
          jsonEncode(<String, dynamic>{
            'fileName': fileName,
            'mimeType': 'application/gzip',
            'parents': <String>['applicationData'],
          }),
        ),
      )
      ..files.add(
        http.MultipartFile.fromBytes(
          'content',
          bytes,
          filename: fileName,
        ),
      );

    final http.StreamedResponse streamed = await request.send();
    final http.Response response = await http.Response.fromStream(streamed);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Huawei Drive upload failed (${response.statusCode})',
        uri,
      );
    }

    final Map<String, dynamic> decoded =
        (jsonDecode(response.body) as Map<String, dynamic>?) ??
            <String, dynamic>{};
    return CloudBackupItem(
      id: (decoded['id'] as String?) ?? '',
      fileName: (decoded['fileName'] as String?) ?? fileName,
      createdAt: DateTime.tryParse((decoded['createdTime'] as String?) ?? '') ??
          DateTime.now().toUtc(),
      sizeBytes: bytes.length,
    );
  }

  @override
  Future<List<CloudBackupItem>> listBackups({
    required String accessToken,
  }) async {
    final Uri uri = Uri.parse(
      "$_baseUrl/files?q='applicationData'+in+parents&orderBy=createdTime+desc&pageSize=20",
    );
    final http.Response response =
        await http.get(uri, headers: _headers(accessToken));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Huawei Drive list failed (${response.statusCode})',
        uri,
      );
    }

    final Map<String, dynamic> decoded =
        (jsonDecode(response.body) as Map<String, dynamic>?) ??
            <String, dynamic>{};
    final List<dynamic> files =
        (decoded['files'] as List<dynamic>?) ?? <dynamic>[];
    return files.whereType<Map<String, dynamic>>().map((Map<String, dynamic> f) {
      return CloudBackupItem(
        id: (f['id'] as String?) ?? '',
        fileName: (f['fileName'] as String?) ?? 'backup.json.gz',
        createdAt: DateTime.tryParse((f['createdTime'] as String?) ?? '') ??
            DateTime.now().toUtc(),
        sizeBytes: (f['size'] as num?)?.toInt(),
      );
    }).toList(growable: false);
  }

  @override
  Future<Uint8List> downloadBackup({
    required String accessToken,
    required String fileId,
  }) async {
    final Uri uri = Uri.parse('$_baseUrl/files/$fileId?form=content');
    final http.Response response =
        await http.get(uri, headers: _headers(accessToken));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Huawei Drive download failed (${response.statusCode})',
        uri,
      );
    }
    return response.bodyBytes;
  }
}
