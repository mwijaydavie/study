import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../coach/worked_practice.dart';
import '../documents/personal_documents.dart';
import '../study_data.dart';
import '../workspace.dart';
import 'cloudinary_client.dart';
import 'study_ai_client.dart';

/// Optional cloud controller for Firebase Auth, Firestore sync, Cloudinary
/// uploads (`Studyapp`), and EC2 n8n AI (`mwijay.duckdns.org`).
///
/// Offline startup never depends on this controller succeeding.
class StudyCloudController extends ChangeNotifier {
  StudyCloudController({
    required this.workspace,
    StudyAiClient? ai,
    CloudinaryUploadClient? cloudinary,
  }) : ai = ai ?? StudyAiClient(),
       cloudinary = cloudinary ?? CloudinaryUploadClient();

  final Workspace workspace;
  final StudyAiClient ai;
  final CloudinaryUploadClient cloudinary;

  bool _initialized = false;
  bool _googleInitialized = false;
  bool _disposed = false;
  String? _initError;
  User? _user;
  List<CloudStudyDocument> _documents = const [];
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _docsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _progressSub;
  String _syncedWeekKey = '';

  bool get initialized => _initialized;
  String? get initError => _initError;
  User? get user => _user;
  bool get isSignedIn => _user != null;
  List<CloudStudyDocument> get documents => _documents;

  Future<void> initialize() async {
    if (_initialized || _disposed) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _initialized = true;
      _initError = null;
      _authSub = FirebaseAuth.instance.authStateChanges().listen(
        _onAuthChanged,
      );
      _onAuthChanged(FirebaseAuth.instance.currentUser);
    } catch (e) {
      _initError = 'Cloud sync unavailable right now (offline mode active).';
    }
    if (!_disposed) notifyListeners();
  }

  void _onAuthChanged(User? nextUser) {
    if (_disposed) return;
    _user = nextUser;
    _docsSub?.cancel();
    _progressSub?.cancel();
    _docsSub = null;
    _progressSub = null;
    if (nextUser == null) {
      _documents = const [];
      notifyListeners();
      return;
    }
    _attachSubscriptions(nextUser.uid);
    notifyListeners();
  }

  void _attachSubscriptions(String uid) {
    final db = FirebaseFirestore.instance;
    _docsSub = db
        .collection('users')
        .doc(uid)
        .collection('documents')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .listen(
          (snap) {
            if (_disposed) return;
            _documents = snap.docs
                .map((d) => CloudStudyDocument.fromMap(d.id, d.data()))
                .toList(growable: false);
            notifyListeners();
          },
          onError: (_) {},
        );

    final weekKey = CampusClock.at(DateTime.now()).weekKey;
    _syncedWeekKey = weekKey;
    _progressSub = db
        .collection('users')
        .doc(uid)
        .collection('progress')
        .doc(weekKey)
        .snapshots()
        .listen(
          (snap) {
            if (_disposed || !snap.exists) return;
            final data = snap.data();
            final raw = data?['doneIds'];
            if (raw is List) {
              final remoteDone = raw.whereType<String>().toSet();
              unawaited(workspace.mergeRemoteWeek(weekKey, remoteDone));
            }
          },
          onError: (_) {},
        );
  }

  Future<void> pushWeekProgress(String weekKey, Set<String> doneIds) async {
    final uid = _user?.uid;
    if (!_initialized || uid == null) return;
    if (_syncedWeekKey != weekKey) {
      _syncedWeekKey = weekKey;
      _attachSubscriptions(uid);
    }
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('progress')
          .doc(weekKey)
          .set({
            'weekKey': weekKey,
            'doneIds': doneIds.take(50).toList(growable: false),
            'updatedAt': DateTime.now().millisecondsSinceEpoch,
          }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<String?> getIdToken() async {
    final current = _user;
    if (!_initialized || current == null) return null;
    try {
      return await current.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Future<void> _upsertProfile(User user, [String? displayName]) async {
    final name = (displayName ?? user.displayName ?? 'Mwijay Davie').trim();
    final payload = <String, Object>{
      'displayName': name.length > 80 ? name.substring(0, 80) : name,
      'cohort': 'UAUT BIT Year 2',
      'preferredLanguage': 'sw',
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      if (user.email != null && user.email!.isNotEmpty)
        'email': user.email!.length > 160
            ? user.email!.substring(0, 160)
            : user.email!,
    };
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set(payload, SetOptions(merge: true));
  }

  Future<void> signInWithEmail(String email, String password) async {
    if (!_initialized) await initialize();
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (cred.user case final signedIn?) {
      await _upsertProfile(signedIn);
    }
  }

  Future<void> registerWithEmail(
    String email,
    String password, {
    String displayName = 'Mwijay Davie',
  }) async {
    if (!_initialized) await initialize();
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (cred.user case final created?) {
      if (displayName.trim().isNotEmpty) {
        await created.updateDisplayName(displayName.trim());
      }
      await _upsertProfile(created, displayName);
    }
  }

  Future<void> signInWithGoogle() async {
    if (!_initialized) await initialize();
    if (kIsWeb) {
      final cred = await FirebaseAuth.instance.signInWithPopup(
        GoogleAuthProvider(),
      );
      if (cred.user case final signedIn?) await _upsertProfile(signedIn);
      return;
    }
    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize();
      _googleInitialized = true;
    }
    final googleUser = await GoogleSignIn.instance.authenticate();
    final googleAuth = googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );
    final cred = await FirebaseAuth.instance.signInWithCredential(credential);
    if (cred.user case final signedIn?) {
      await _upsertProfile(signedIn);
    }
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    if (!kIsWeb && _googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await FirebaseAuth.instance.signOut();
  }

  Future<CloudStudyDocument> uploadLocalDocument({
    required PersonalDocument document,
    required Uint8List bytes,
    required String course,
  }) async {
    final uid = _user?.uid;
    if (uid == null) {
      throw StateError('Sign in to Cloud Sync first before backing up files.');
    }
    final uploaded = await cloudinary.uploadBytes(
      bytes: bytes,
      fileName: document.name,
      uid: uid,
      docId: document.id,
      course: course,
      mime: document.mime,
      localVaultId: document.id,
    );
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('documents')
        .doc(uploaded.id)
        .set(uploaded.toFirestoreMap(), SetOptions(merge: true));
    return uploaded;
  }

  Future<StudyAnalysisKit> analyzeCloudDocument(
    CloudStudyDocument doc, {
    String language = 'sw',
  }) async {
    final idToken = await getIdToken();
    final kit = await ai.analyzeMaterial(
      cloudinaryUrl: doc.cloudinaryUrl,
      format: doc.format,
      fileName: doc.name,
      course: doc.course,
      language: language,
      idToken: idToken,
    );
    final uid = _user?.uid;
    if (uid != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('documents')
          .doc(doc.id)
          .set({
            'id': doc.id,
            'name': doc.name,
            'course': doc.course,
            'format': doc.format,
            'bytes': doc.bytes,
            'resourceType': doc.resourceType,
            'cloudinaryPublicId': doc.cloudinaryPublicId,
            'cloudinaryUrl': doc.cloudinaryUrl,
            'createdAt': doc.createdAt,
            'updatedAt': now,
            'aiSummary': kit.summary,
            'aiKeyPoints': kit.keyPoints,
            'aiQuiz': kit.quiz.map((q) => q.toJson()).toList(growable: false),
            'aiAnalyzedAt': now,
          }, SetOptions(merge: true));
    }
    return kit;
  }

  Future<void> removeCloudDocument(CloudStudyDocument doc) async {
    final uid = _user?.uid;
    if (uid == null) return;
    final idToken = await getIdToken();
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('documents')
        .doc(doc.id)
        .delete();
    if (idToken != null &&
        idToken.isNotEmpty &&
        doc.cloudinaryPublicId.isNotEmpty) {
      try {
        await ai.deleteCloudinaryAsset(
          idToken: idToken,
          publicId: doc.cloudinaryPublicId,
          resourceType: doc.resourceType,
        );
      } catch (_) {}
    }
  }

  Future<StudyAiReply> askTutor({
    required String message,
    String course = '',
    String context = '',
    List<Map<String, String>> history = const [],
    String language = 'sw',
  }) async {
    final idToken = await getIdToken();
    return ai.askTutor(
      message: message,
      course: course,
      context: context,
      history: history,
      language: language,
      idToken: idToken,
    );
  }

  Future<WorkedAiExplanation> explainWorkedLesson({
    required String packId,
    required WorkedQuestion item,
    required String source,
    String language = 'sw',
  }) async {
    final idToken = await getIdToken();
    return ai.explainWorkedLesson(
      packId: packId,
      item: item,
      source: source,
      language: language,
      idToken: idToken,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_authSub?.cancel());
    unawaited(_docsSub?.cancel());
    unawaited(_progressSub?.cancel());
    super.dispose();
  }
}
