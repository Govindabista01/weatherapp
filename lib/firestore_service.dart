import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final CollectionReference users = FirebaseFirestore.instance.collection('users');

  Future<void> saveUserData({
    required String uid,
    required String name,
    required String email,
    String? photoUrl,
  }) async {
    await users.doc(uid).set({
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'lastLogin': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
  final CollectionReference notes = FirebaseFirestore.instance.collection(
    'notes',
  );

  Future<void> addNote(String text, String userId) async {
    await notes.add({
      'text': text,
      'userId': userId,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getNotes(String userId) {
    return notes
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  Future<void> updateNote(String noteId, String newText) async {
    await notes.doc(noteId).update({'text': newText});
  }

  Future<void> deleteNote(String noteId) async {
    await notes.doc(noteId).delete();
  }
}
