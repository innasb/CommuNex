import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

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

  /// Upload avatar image to Firebase Storage and update Firestore photoUrl
  Future<String> uploadAvatar({
    required String uid,
    required XFile imageFile,
  }) async {
    final ref = _storage.ref().child('avatars/$uid.jpg');

    if (kIsWeb) {
      final bytes = await imageFile.readAsBytes();
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    } else {
      await ref.putFile(File(imageFile.path));
    }

    final downloadUrl = await ref.getDownloadURL();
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
