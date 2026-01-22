import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class GoogleDriveService {
  static final GoogleDriveService _instance = GoogleDriveService._internal();
  factory GoogleDriveService() => _instance;
  GoogleDriveService._internal();

  // OAuth Client ID for Desktop/Windows
  static final _clientId = ClientId(
    '745555149583-q8d3k5j3c3uum6o9ika6c4tht622bb4h.apps.googleusercontent.com',
    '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',
  );

  static const _scopes = [drive.DriveApi.driveFileScope];

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      drive.DriveApi.driveFileScope,
    ],
  );

  GoogleSignInAccount? _currentUser;
  drive.DriveApi? _driveApi;
  String? _vehiclesFolderId;
  String? _organizationFolderId;
  AutoRefreshingAuthClient? _authClient;

  bool get isSignedIn => _currentUser != null || _authClient != null;

  bool get _isDesktop {
    if (kIsWeb) return false;
    return Platform.isWindows || Platform.isLinux || Platform.isMacOS;
  }

  Future<bool> signIn() async {
    if (_isDesktop) {
      return _signInDesktop();
    } else {
      return _signInMobile();
    }
  }

  Future<bool> _signInMobile() async {
    try {
      _currentUser = await _googleSignIn.signIn();
      if (_currentUser == null) return false;

      final authHeaders = await _currentUser!.authHeaders;
      final authenticateClient = GoogleAuthClient(authHeaders);
      _driveApi = drive.DriveApi(authenticateClient);

      await _getOrCreateVehiclesFolder();
      return true;
    } catch (e) {
      debugPrint('Google Sign In Error: $e');
      return false;
    }
  }

  Future<bool> _signInDesktop() async {
    try {
      _authClient = await clientViaUserConsent(
        _clientId,
        _scopes,
        (url) async {
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
      );

      _driveApi = drive.DriveApi(_authClient!);
      await _getOrCreateVehiclesFolder();
      return true;
    } catch (e) {
      debugPrint('Desktop Sign In Error: $e');
      return false;
    }
  }

  Future<void> signOut() async {
    if (_isDesktop) {
      _authClient?.close();
      _authClient = null;
    } else {
      await _googleSignIn.signOut();
      _currentUser = null;
    }
    _driveApi = null;
    _vehiclesFolderId = null;
    _organizationFolderId = null;
  }

  Future<bool> signInSilently() async {
    if (_isDesktop) {
      // Desktop doesn't support silent sign in without stored credentials
      return false;
    }

    try {
      _currentUser = await _googleSignIn.signInSilently();
      if (_currentUser == null) return false;

      final authHeaders = await _currentUser!.authHeaders;
      final authenticateClient = GoogleAuthClient(authHeaders);
      _driveApi = drive.DriveApi(authenticateClient);

      await _getOrCreateVehiclesFolder();
      return true;
    } catch (e) {
      debugPrint('Silent Sign In Error: $e');
      return false;
    }
  }

  Future<void> _getOrCreateVehiclesFolder() async {
    if (_driveApi == null) return;

    try {
      final existingFolder = await _driveApi!.files.list(
        q: "name = 'VehicleDocuments' and mimeType = 'application/vnd.google-apps.folder' and trashed = false",
        spaces: 'drive',
      );

      if (existingFolder.files != null && existingFolder.files!.isNotEmpty) {
        _vehiclesFolderId = existingFolder.files!.first.id;
      } else {
        final folderMetadata = drive.File()
          ..name = 'VehicleDocuments'
          ..mimeType = 'application/vnd.google-apps.folder';

        final createdFolder = await _driveApi!.files.create(folderMetadata);
        _vehiclesFolderId = createdFolder.id;
      }
    } catch (e) {
      debugPrint('Error creating/getting folder: $e');
    }
  }

  Future<String?> uploadFile({
    required String filePath,
    required String fileName,
    required String vehicleId,
    required String documentType,
  }) async {
    if (_driveApi == null) {
      final signedIn = await signIn();
      if (!signedIn) {
        throw Exception('يجب تسجيل الدخول إلى Google أولاً');
      }
    }

    try {
      String? vehicleFolderId = await _getOrCreateVehicleFolder(vehicleId);
      if (vehicleFolderId == null) {
        throw Exception('فشل في إنشاء مجلد السيارة');
      }

      final file = File(filePath);
      final fileStream = file.openRead();
      final fileLength = await file.length();

      final mimeType = _getMimeType(fileName);

      final driveFile = drive.File()
        ..name = '${documentType}_$fileName'
        ..parents = [vehicleFolderId];

      final response = await _driveApi!.files.create(
        driveFile,
        uploadMedia: drive.Media(fileStream, fileLength, contentType: mimeType),
      );

      if (response.id != null) {
        await _driveApi!.permissions.create(
          drive.Permission()
            ..type = 'anyone'
            ..role = 'reader',
          response.id!,
        );

        return 'https://drive.google.com/file/d/${response.id}/view';
      }

      return null;
    } catch (e) {
      debugPrint('Upload Error: $e');
      throw Exception('فشل في رفع الملف: $e');
    }
  }

  Future<String?> _getOrCreateVehicleFolder(String vehicleId) async {
    if (_driveApi == null || _vehiclesFolderId == null) return null;

    try {
      final existingFolder = await _driveApi!.files.list(
        q: "name = '$vehicleId' and '$_vehiclesFolderId' in parents and mimeType = 'application/vnd.google-apps.folder' and trashed = false",
        spaces: 'drive',
      );

      if (existingFolder.files != null && existingFolder.files!.isNotEmpty) {
        return existingFolder.files!.first.id;
      }

      final folderMetadata = drive.File()
        ..name = vehicleId
        ..mimeType = 'application/vnd.google-apps.folder'
        ..parents = [_vehiclesFolderId!];

      final createdFolder = await _driveApi!.files.create(folderMetadata);
      return createdFolder.id;
    } catch (e) {
      debugPrint('Error creating vehicle folder: $e');
      return null;
    }
  }

  Future<bool> deleteFile(String fileUrl) async {
    if (_driveApi == null) return false;

    try {
      final fileId = _extractFileId(fileUrl);
      if (fileId == null) return false;

      await _driveApi!.files.delete(fileId);
      return true;
    } catch (e) {
      debugPrint('Delete Error: $e');
      return false;
    }
  }

  String? _extractFileId(String url) {
    final regex = RegExp(r'/d/([a-zA-Z0-9_-]+)');
    final match = regex.firstMatch(url);
    return match?.group(1);
  }

  String _getMimeType(String fileName) {
    final extension = fileName.toLowerCase().split('.').last;
    switch (extension) {
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      default:
        return 'application/octet-stream';
    }
  }

  String? get userEmail => _currentUser?.email;
  String? get userName => _currentUser?.displayName;
  String? get userPhoto => _currentUser?.photoUrl;

  // ==================== Organization Documents ====================

  Future<void> _getOrCreateOrganizationFolder() async {
    if (_driveApi == null) return;

    try {
      final existingFolder = await _driveApi!.files.list(
        q: "name = 'OrganizationDocuments' and mimeType = 'application/vnd.google-apps.folder' and trashed = false",
        spaces: 'drive',
      );

      if (existingFolder.files != null && existingFolder.files!.isNotEmpty) {
        _organizationFolderId = existingFolder.files!.first.id;
      } else {
        final folderMetadata = drive.File()
          ..name = 'OrganizationDocuments'
          ..mimeType = 'application/vnd.google-apps.folder';

        final createdFolder = await _driveApi!.files.create(folderMetadata);
        _organizationFolderId = createdFolder.id;
      }
    } catch (e) {
      debugPrint('Error creating/getting organization folder: $e');
    }
  }

  Future<String?> uploadOrganizationFile({
    required String filePath,
    required String fileName,
    required String documentId,
  }) async {
    if (_driveApi == null) {
      final signedIn = await signIn();
      if (!signedIn) {
        throw Exception('يجب تسجيل الدخول إلى Google أولاً');
      }
    }

    try {
      if (_organizationFolderId == null) {
        await _getOrCreateOrganizationFolder();
      }

      if (_organizationFolderId == null) {
        throw Exception('فشل في إنشاء مجلد المؤسسة');
      }

      final file = File(filePath);
      final fileStream = file.openRead();
      final fileLength = await file.length();

      final mimeType = _getMimeType(fileName);

      final driveFile = drive.File()
        ..name = '${documentId}_$fileName'
        ..parents = [_organizationFolderId!];

      final response = await _driveApi!.files.create(
        driveFile,
        uploadMedia: drive.Media(fileStream, fileLength, contentType: mimeType),
      );

      if (response.id != null) {
        await _driveApi!.permissions.create(
          drive.Permission()
            ..type = 'anyone'
            ..role = 'reader',
          response.id!,
        );

        return 'https://drive.google.com/file/d/${response.id}/view';
      }

      return null;
    } catch (e) {
      debugPrint('Upload Organization File Error: $e');
      throw Exception('فشل في رفع الملف: $e');
    }
  }
}

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}
