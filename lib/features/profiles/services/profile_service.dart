import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../core/config/api_config.dart';
import '../models/history_item.dart';
import '../models/saved_item.dart';
import '../models/user_profile.dart';


class ProfileApiException implements Exception {
  final String message;

  const ProfileApiException(this.message);

  @override
  String toString() => message;
}


class ProfileService {
  final CookieRequest request;

  const ProfileService(this.request);

  String _url(String path) => '${ApiConfig.baseUrl}$path';


  static String? resolveMediaUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    if (rawUrl.startsWith('/')) {
      return '${ApiConfig.baseUrl}$rawUrl';
    }
    return '${ApiConfig.baseUrl}/$rawUrl';
  }


  Future<bool> checkSession() async {
    await request.init();
    if (!request.loggedIn) return false;
    try {
      final response = await request.get(_url('/api/auth/login/'));
      if (response is Map && response['authenticated'] == true) {
        return true;
      }
      request.loggedIn = false;
      return false;
    } catch (_) {
      return request.loggedIn;
    }
  }

 
  Future<void> login({
    required String username,
    required String password,
  }) async {
    final response = await request.login(_url('/api/auth/login/'), {
      'username': username.trim(),
      'password': password,
    });
    if (response is Map && response['status'] == true) {
      return;
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Invalid username or password.'),
    );
  }

 
  Future<void> register({
    required String username,
    required String email,
    required String password,
    required String password2,
    List<String> diet = const [],
    List<String> allergies = const [],
    Uint8List? profilePictureBytes,
    String? profilePictureFilename,
  }) async {
    if (profilePictureBytes != null && profilePictureBytes.isNotEmpty) {
      return _registerMultipart(
        username: username,
        email: email,
        password: password,
        password2: password2,
        diet: diet,
        allergies: allergies,
        profilePictureBytes: profilePictureBytes,
        profilePictureFilename: profilePictureFilename ?? 'profile.jpg',
      );
    }

    final response = await request.postJson(
      _url('/api/auth/register/'),
      jsonEncode({
        'username': username.trim(),
        'email': email.trim(),
        'password': password,
        'password2': password2,
        'diet': diet,
        'allergies': allergies,
      }),
    );
    if (response is Map && response['status'] == true) {
      return;
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Registration failed.'),
    );
  }

  Future<void> _registerMultipart({
    required String username,
    required String email,
    required String password,
    required String password2,
    required List<String> diet,
    required List<String> allergies,
    required Uint8List profilePictureBytes,
    required String profilePictureFilename,
  }) async {
    final multipart = http.MultipartRequest(
      'POST',
      Uri.parse(_url('/api/auth/register/')),
    );

    multipart.fields['username'] = username.trim();
    multipart.fields['email'] = email.trim();
    multipart.fields['password'] = password;
    multipart.fields['password2'] = password2;
    multipart.fields['diet'] = jsonEncode(diet);
    multipart.fields['allergies'] = jsonEncode(allergies);
    multipart.files.add(
      http.MultipartFile.fromBytes(
        'profile_picture',
        profilePictureBytes,
        filename: profilePictureFilename,
      ),
    );

    final client = http.Client();
    if (kIsWeb) {
      // ignore: avoid_dynamic_calls
      (client as dynamic).withCredentials = true;
    }

    try {
      final streamed = await client.send(multipart);
      final body = await streamed.stream.bytesToString();
      final decoded = jsonDecode(body);
      if (streamed.statusCode >= 200 &&
          streamed.statusCode < 300 &&
          decoded is Map &&
          decoded['status'] == true) {
        return;
      }
      throw ProfileApiException(
        _extractError(decoded, fallback: 'Registration failed.'),
      );
    } finally {
      client.close();
    }
  }


  Future<void> logout() async {
    await request.logout(_url('/api/auth/logout/'));
  }

  Future<UserProfile> fetchProfile() async {
    final response = await request.get(_url('/api/auth/profile/'));
    if (response is Map<String, dynamic> && response.containsKey('username')) {
      return UserProfile.fromJson(response);
    }
    if (response is Map && response.containsKey('username')) {
      return UserProfile.fromJson(Map<String, dynamic>.from(response));
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Unable to load your profile.'),
    );
  }


  Future<UserProfile> updateAccount({
    required String fullName,
    required String dateOfBirth,
    required String domicile,
    Uint8List? imageBytes,
    String? imageFilename,
  }) async {
    if (imageBytes != null && imageBytes.isNotEmpty) {
      return _updateAccountMultipart(
        fullName: fullName,
        dateOfBirth: dateOfBirth,
        domicile: domicile,
        imageBytes: imageBytes,
        imageFilename: imageFilename ?? 'profile.jpg',
      );
    }

    final response = await request.postJson(
      _url('/api/auth/profile/'),
      jsonEncode({
        'full_name': fullName.trim(),
        'date_of_birth': dateOfBirth.trim(),
        'domicile': domicile.trim(),
      }),
    );

    if (response is Map && response['status'] == true && response['profile'] is Map) {
      return UserProfile.fromJson(
        Map<String, dynamic>.from(response['profile'] as Map),
      );
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Could not save account changes.'),
    );
  }

  Future<UserProfile> _updateAccountMultipart({
    required String fullName,
    required String dateOfBirth,
    required String domicile,
    required Uint8List imageBytes,
    required String imageFilename,
  }) async {
    await request.init();
    final multipart = http.MultipartRequest(
      'PATCH',
      Uri.parse(_url('/api/auth/profile/')),
    );

    // Reuse the session cookie managed by pbp_django_auth.
    final cookieHeader = request.headers['cookie'];
    if (cookieHeader != null && cookieHeader.isNotEmpty) {
      multipart.headers['cookie'] = cookieHeader;
    }

    multipart.fields['full_name'] = fullName.trim();
    multipart.fields['date_of_birth'] = dateOfBirth.trim();
    multipart.fields['domicile'] = domicile.trim();
    multipart.files.add(
      http.MultipartFile.fromBytes(
        'profile_picture',
        imageBytes,
        filename: imageFilename,
      ),
    );

    final client = http.Client();
    if (kIsWeb) {
      // ignore: avoid_dynamic_calls
      (client as dynamic).withCredentials = true;
    }

    try {
      final streamed = await client.send(multipart);
      final body = await streamed.stream.bytesToString();
      final decoded = jsonDecode(body);
      if (streamed.statusCode >= 200 &&
          streamed.statusCode < 300 &&
          decoded is Map &&
          decoded['profile'] is Map) {
        return UserProfile.fromJson(
          Map<String, dynamic>.from(decoded['profile'] as Map),
        );
      }
      throw ProfileApiException(
        _extractError(decoded, fallback: 'Failed to upload profile picture.'),
      );
    } finally {
      client.close();
    }
  }


  Future<UserProfile> removeProfilePicture() async {
    final response = await request.post(
      _url('/api/auth/profile/picture/delete/'),
      {},
    );
    if (response is Map && response['status'] == true && response['profile'] is Map) {
      return UserProfile.fromJson(
        Map<String, dynamic>.from(response['profile'] as Map),
      );
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Could not remove profile picture.'),
    );
  }

  Future<UserProfile> updatePreferences({
    required List<String> diet,
    required List<String> allergies,
    int? calorieTarget,
  }) async {
    final response = await request.postJson(
      _url('/api/auth/profile/'),
      jsonEncode({
        'diet': diet,
        'allergies': allergies,
        'calorie_target': calorieTarget,
      }),
    );
    if (response is Map && response['status'] == true && response['profile'] is Map) {
      return UserProfile.fromJson(
        Map<String, dynamic>.from(response['profile'] as Map),
      );
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Could not save preferences.'),
    );
  }

  /// Changes the user's password via `/api/auth/password/change/` (MB32).
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final response = await request.postJson(
      _url('/api/auth/password/change/'),
      jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      }),
    );
    if (response is Map && response['status'] == true) {
      return;
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Could not change password.'),
    );
  }

 
  Future<void> deleteAccount() async {
    final response = await request.post(
      _url('/api/auth/profile/delete/'),
      {},
    );
    if (response is Map && response['status'] == true) {
      request.loggedIn = false;
      request.cookies = {};
      request.jsonData = {};
      return;
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Could not delete account.'),
    );
  }


  Future<List<SavedItem>> fetchSavedItems({String category = 'all'}) async {
    final response = await request.get(
      _url('/api/auth/saved/?category=$category'),
    );
    if (response is Map && response['items'] is List) {
      return (response['items'] as List)
          .map((item) => SavedItem.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Could not load saved collection.'),
    );
  }

  /// Removes a saved record by type and primary key.
  Future<void> removeSavedItem({
    required String itemType,
    required int id,
  }) async {
    final response = await request.post(
      _url('/api/auth/saved/$itemType/$id/remove/'),
      {},
    );
    if (response is Map && response['status'] == true) {
      return;
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Could not remove saved item.'),
    );
  }


  Future<List<HistoryItem>> fetchHistory() async {
    final response = await request.get(_url('/api/auth/history/'));
    if (response is Map && response['items'] is List) {
      return (response['items'] as List)
          .map((item) => HistoryItem.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Could not load viewing history.'),
    );
  }

  /// Removes one item from viewing history.
  Future<void> removeHistoryItem(int id) async {
    final response = await request.post(
      _url('/api/auth/history/$id/delete/'),
      {},
    );
    if (response is Map && response['status'] == true) {
      return;
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Could not remove history item.'),
    );
  }

  /// Clears all viewing history items for the current user.
  Future<void> clearHistory() async {
    final response = await request.post(_url('/api/auth/history/clear/'), {});
    if (response is Map && response['status'] == true) {
      return;
    }
    throw ProfileApiException(
      _extractError(response, fallback: 'Could not clear history.'),
    );
  }



  String _extractError(dynamic response, {required String fallback}) {
    if (response is! Map) return fallback;

    if (response['errors'] is Map) {
      final errors = response['errors'] as Map;
      final messages = <String>[];
      for (final entry in errors.entries) {
        final val = entry.value;
        if (val is List && val.isNotEmpty) {
          messages.add(val.first.toString());
        } else if (val != null) {
          messages.add(val.toString());
        }
      }
      if (messages.isNotEmpty) {
        return messages.join('\n');
      }
    }

    if (response['message'] != null && response['message'].toString().isNotEmpty) {
      return response['message'].toString();
    }
    if (response['detail'] != null && response['detail'].toString().isNotEmpty) {
      return response['detail'].toString();
    }
    return fallback;
  }
}
