import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import 'package:communex/core/services/media_upload_service.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MediaUploadService _mediaUpload = MediaUploadService();

  /// Update display name and/or status for a user
  Future<void> updateProfile({
    required String uid,
    String? displayName,
    String? status,
  }) async {
    final updates = <String, dynamic>{};
    if (displayName != null) updates['displayName'] = displayName.trim();
    if (status != null) updates['status'] = status.trim();

    if (updates.isNotEmpty) {
      await _firestore.collection('users').doc(uid).update(updates);
    }
  }

  /// Upload avatar image to Cloudinary and update Firestore photoUrl
  Future<String> uploadAvatar({
    required String uid,
    required XFile imageFile,
  }) async {
    final downloadUrl = await _mediaUpload.uploadImage(
      imageFile: imageFile,
      folder: 'communex/avatars',
    );
    await _firestore.collection('users').doc(uid).update({
      'photoUrl': downloadUrl,
    });
    return downloadUrl;
  }

  /// Update user online presence and lastSeen timestamp
  Future<void> setPresence({
    required String uid,
    required bool isOnline,
  }) async {
    await _firestore.collection('users').doc(uid).set({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
