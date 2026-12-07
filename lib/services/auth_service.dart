import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import '../firebase_options.dart';
import '../models/admin_models.dart';
import '../models/app_user_model.dart';
import 'admin_repository.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const String primaryAdminEmail = AppUser.primaryAdminEmail;

  static bool isAdminEmail(String? email) => AppUser.isAdminEmail(email);

  static bool isCleanerEmail(String? email) =>
      AdminRepository().isCleanerEmail(email);

  static String formatPhoneE164Id(String raw) {
    final digits = AdminRepository.normalizePhoneDigits(raw);
    if (digits.isEmpty) return '';
    return '+62$digits';
  }

  String resolveSignInIdentifierToEmail(String identifier) {
    final clean = identifier.trim();
    if (clean.contains('@')) return clean.toLowerCase();
    final customerMatch = AdminRepository().findCustomerByPhone(clean);
    if (customerMatch != null && customerMatch.email.isNotEmpty) {
      return customerMatch.email.trim().toLowerCase();
    }
    final cleanerMatch = AdminRepository().findCleanerByPhone(clean);
    if (cleanerMatch != null && cleanerMatch.email.isNotEmpty) {
      return cleanerMatch.email.trim().toLowerCase();
    }
    throw Exception(
      'Nomor HP +62${AdminRepository.normalizePhoneDigits(clean)} belum terhubung dengan akun manapun. Gunakan email terdaftar atau Daftar Cepat terlebih dahulu.',
    );
  }

  static UserRole resolveRoleForEmail(
    String? email, {
    UserRole fallback = UserRole.customer,
  }) {
    if (isAdminEmail(email)) return UserRole.admin;
    if (isCleanerEmail(email)) return UserRole.cleaner;
    return AppUser.resolveRoleForEmail(email, requestedRole: fallback);
  }

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  GoogleSignIn? _googleSignInInstance;
  GoogleSignIn get _googleSignIn => _googleSignInInstance ??= GoogleSignIn();

  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;

  // Stream current logged in user
  Stream<User?> get authStateChanges {
    if (!_isFirebaseReady) return const Stream.empty();
    try {
      return _auth.authStateChanges();
    } catch (_) {
      return const Stream.empty();
    }
  }

  User? get currentUser {
    if (!_isFirebaseReady) return null;
    try {
      return _auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  String? get currentUserEmail => currentUser?.email;

  bool get isCurrentUserAdmin => isAdminEmail(currentUserEmail);

  bool get isCurrentUserCleaner => isCleanerEmail(currentUserEmail);

  // 1. DAFTAR AKUN BARU PELANGGAN (Email & Password + Phone + Klaster DIY + Firestore Profile)
  Future<AppUser> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String city,
    required String password,
  }) async {
    await AdminRepository().ensureLoaded();
    final normalizedEmail = email.trim().toLowerCase();
    final formattedPhone = formatPhoneE164Id(phoneNumber);
    final effectivePhone = formattedPhone.isNotEmpty ? formattedPhone : phoneNumber.trim();

    if (!_isFirebaseReady) {
      final resolvedRole = await _resolveRoleWithWhitelist(normalizedEmail);
      final localUser = AppUser(
        uid: 'local-cust-${DateTime.now().millisecondsSinceEpoch % 100000}',
        fullName: fullName.trim(),
        email: normalizedEmail,
        phoneNumber: effectivePhone,
        city: city.trim(),
        role: resolvedRole,
        createdAt: DateTime.now(),
      );
      if (resolvedRole == UserRole.customer) {
        AdminRepository().upsertCustomerFromAuth(
          uid: localUser.uid,
          fullName: localUser.fullName,
          email: localUser.email,
          phoneNumber: localUser.phoneNumber,
          cityArea: localUser.city,
        );
      }
      return localUser;
    }

    // A. Buat kredensial di Firebase Authentication
    final UserCredential cred = await _auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final User? user = cred.user;
    if (user == null) {
      throw Exception('Gagal membuat kredensial akun pengguna.');
    }

    await user.updateDisplayName(fullName.trim());

    final resolvedRole = await _resolveRoleWithWhitelist(normalizedEmail);

    final newUser = AppUser(
      uid: user.uid,
      fullName: fullName.trim(),
      email: normalizedEmail,
      phoneNumber: effectivePhone,
      city: city.trim(),
      role: resolvedRole,
      createdAt: DateTime.now(),
    );

    try {
      await _firestore.collection('users').doc(user.uid).set(newUser.toMap());
    } catch (e) {
      debugPrint('[AuthService] Gagal simpan profil register ke Firestore: $e');
    }

    if (resolvedRole == UserRole.customer) {
      AdminRepository().upsertCustomerFromAuth(
        uid: newUser.uid,
        fullName: newUser.fullName,
        email: newUser.email,
        phoneNumber: newUser.phoneNumber,
        cityArea: newUser.city,
      );
    }

    return newUser;
  }

  // 1B. PENDAFTARAN MANDIRI CALON MITRA ALA GOPARTNER (Masuk antrean Pending KYC Admin)
  Future<AppUser> registerPartnerApplicant({
    required String fullName,
    required String email,
    required String phoneNumber,
    required DiyZone subCluster,
    required String zoneDetail,
    required String specialization,
    required String bankAccount,
    required int experienceYears,
    required bool hasSkckDoc,
    required bool hasHealthDoc,
    required String ktpNumber,
    required String password,
  }) async {
    await AdminRepository().ensureLoaded();
    final normalizedEmail = email.trim().toLowerCase();
    if (isAdminEmail(normalizedEmail)) {
      throw Exception('Email Admin Utama tidak dapat mendaftar sebagai Mitra Kebersihan.');
    }
    if (isCleanerEmail(normalizedEmail)) {
      throw Exception('Email ini sudah terdaftar sebagai Mitra. Silakan masuk lewat tab Masuk.');
    }

    final formattedPhone = formatPhoneE164Id(phoneNumber);
    final effectivePhone = formattedPhone.isNotEmpty ? formattedPhone : phoneNumber.trim();

    final applicant = AdminRepository().submitPartnerApplication(
      name: fullName,
      email: normalizedEmail,
      phone: effectivePhone,
      subCluster: subCluster,
      zoneDetail: zoneDetail,
      specialization: specialization,
      bankAccount: bankAccount,
      experienceYears: experienceYears,
      hasSkckDoc: hasSkckDoc,
      hasHealthDoc: hasHealthDoc,
      ktpNumber: ktpNumber,
    );

    if (!_isFirebaseReady) {
      return AppUser(
        uid: applicant.profile.id,
        fullName: fullName.trim(),
        email: normalizedEmail,
        phoneNumber: effectivePhone,
        city: zoneDetail.trim().isEmpty ? subCluster.label : zoneDetail.trim(),
        role: UserRole.cleaner,
        createdAt: DateTime.now(),
      );
    }

    try {
      await _firestore.collection('cleaner_whitelist').doc(normalizedEmail).set({
        'email': normalizedEmail,
        'fullName': fullName.trim(),
        'role': UserRole.cleaner.name,
        'kycStatus': 'pending',
        'createdAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('[AuthService] Gagal tulis cleaner_whitelist pendaftaran mitra: $e');
    }

    final UserCredential cred = await _auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );
    final user = cred.user;
    if (user == null) {
      throw Exception('Gagal membuat kredensial Portal Pekerja.');
    }
    await user.updateDisplayName(fullName.trim());

    final profile = AppUser(
      uid: user.uid,
      fullName: fullName.trim(),
      email: normalizedEmail,
      phoneNumber: effectivePhone,
      city: zoneDetail.trim().isEmpty ? subCluster.label : zoneDetail.trim(),
      role: UserRole.cleaner,
      createdAt: DateTime.now(),
    );
    try {
      await _firestore.collection('users').doc(user.uid).set(profile.toMap());
    } catch (e) {
      debugPrint('[AuthService] Gagal simpan profil mitra ke Firestore: $e');
    }
    return profile;
  }

  // 2. MASUK DENGAN EMAIL ATAU NOMOR HP (+62)
  Future<AppUser> signInWithIdentifierAndPassword({
    required String identifier,
    required String password,
  }) async {
    await AdminRepository().ensureLoaded();
    final email = resolveSignInIdentifierToEmail(identifier);
    return signInWithEmailAndPassword(email: email, password: password);
  }

  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    await AdminRepository().ensureLoaded();
    final normalizedEmail = email.trim().toLowerCase();
    if (!_isFirebaseReady) {
      final resolvedRole = await _resolveRoleWithWhitelist(normalizedEmail);
      final existingCustomer = AdminRepository().findCustomerByEmail(normalizedEmail);
      final existingCleaner = AdminRepository().findCleanerByEmail(normalizedEmail);
      final displayName = existingCleaner?.profile.name ??
          existingCustomer?.fullName ??
          (resolvedRole == UserRole.admin ? 'Admin JoCleanCare' : 'Pelanggan JoClean');
      final localUser = AppUser(
        uid: existingCleaner?.profile.id ??
            existingCustomer?.uid ??
            'local-${normalizedEmail.hashCode.abs()}',
        fullName: displayName,
        email: normalizedEmail,
        phoneNumber: existingCleaner?.phoneNumber ?? existingCustomer?.phoneNumber,
        city: existingCleaner?.zoneDetail ?? existingCustomer?.cityArea,
        role: resolvedRole,
        createdAt: DateTime.now(),
      );
      if (resolvedRole == UserRole.customer) {
        AdminRepository().upsertCustomerFromAuth(
          uid: localUser.uid,
          fullName: localUser.fullName,
          email: localUser.email,
          phoneNumber: localUser.phoneNumber,
          cityArea: localUser.city,
        );
      }
      return localUser;
    }

    final UserCredential cred = await _auth.signInWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final User? user = cred.user;
    if (user == null) {
      throw Exception('Pengguna tidak ditemukan.');
    }

    return getUserProfile(user.uid, fallbackEmail: user.email ?? email);
  }

  // 2B. KIRIM TAUTAN RESET KATA SANDI (Lupa Sandi)
  Future<String> sendPasswordReset(String identifier) async {
    await AdminRepository().ensureLoaded();
    final email = resolveSignInIdentifierToEmail(identifier);
    if (!email.contains('@')) {
      throw Exception('Format email tujuan reset sandi tidak valid.');
    }
    if (!_isFirebaseReady) {
      return email;
    }
    await _auth.sendPasswordResetEmail(email: email);
    return email;
  }

  // 3. MASUK / DAFTAR MENGGUNAKAN GOOGLE
  Future<AppUser> signInWithGoogle() async {
    await AdminRepository().ensureLoaded();
    if (!_isFirebaseReady) {
      throw Exception('Login Google membutuhkan konfigurasi Firebase Android aktif. Silakan masuk dengan Email atau Daftar.');
    }
    User? user;

    if (kIsWeb) {
      final GoogleAuthProvider authProvider = GoogleAuthProvider();
      authProvider.addScope('email');
      authProvider.addScope('profile');
      authProvider.setCustomParameters({'prompt': 'select_account'});

      try {
        final UserCredential cred = await _auth.signInWithPopup(authProvider);
        user = cred.user;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user') {
          throw Exception('Login Google dibatalkan oleh pengguna.');
        }
        rethrow;
      }
    } else {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Login Google dibatalkan oleh pengguna.');
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential cred = await _auth.signInWithCredential(credential);
      user = cred.user;
    }

    if (user == null) {
      throw Exception('Gagal mengautentikasi akun Google.');
    }

    final userEmail = (user.email ?? '').trim().toLowerCase();
    final resolvedRole = await _resolveRoleWithWhitelist(userEmail);
    final fallbackUser = AppUser(
      uid: user.uid,
      fullName: user.displayName ?? 'Pengguna JoClean',
      email: userEmail,
      photoUrl: user.photoURL,
      role: resolvedRole,
      createdAt: DateTime.now(),
    );

    final resolvedProfile = await _loadOrCreateProfile(
      uid: user.uid,
      fallbackUser: fallbackUser,
    );

    if (resolvedProfile.role == UserRole.customer) {
      AdminRepository().upsertCustomerFromAuth(
        uid: resolvedProfile.uid,
        fullName: resolvedProfile.fullName,
        email: resolvedProfile.email,
        phoneNumber: resolvedProfile.phoneNumber,
        cityArea: resolvedProfile.city,
      );
    }

    return resolvedProfile;
  }

  // 4. KHUSUS ADMIN: BUAT AKUN PEKERJA TANPA LOGOUT SESI ADMIN
  Future<String?> provisionWorkerAuthAccount({
    required String email,
    required String password,
    required String fullName,
    String? phoneNumber,
    String? city,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) return null;

    if (!_isFirebaseReady) {
      return 'Akun pekerja didaftarkan di cache lokal (mode offline).';
    }

    try {
      await _firestore.collection('cleaner_whitelist').doc(normalizedEmail).set({
        'email': normalizedEmail,
        'fullName': fullName.trim(),
        'role': UserRole.cleaner.name,
        'createdAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('[AuthService] Gagal tulis cleaner_whitelist Firestore: $e');
    }

    if (password.trim().length < 6) {
      return 'Email pekerja $normalizedEmail siap masuk lewat Google Sign-In.';
    }

    FirebaseApp? tempApp;
    try {
      tempApp = await Firebase.initializeApp(
        name: 'workerProvisioner_${DateTime.now().millisecondsSinceEpoch}',
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final tempAuth = FirebaseAuth.instanceFor(app: tempApp);
      final cred = await tempAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password.trim(),
      );
      final workerUser = cred.user;
      if (workerUser != null) {
        await workerUser.updateDisplayName(fullName.trim());
        final profile = AppUser(
          uid: workerUser.uid,
          fullName: fullName.trim(),
          email: normalizedEmail,
          phoneNumber: phoneNumber?.trim(),
          city: city?.trim(),
          role: UserRole.cleaner,
          createdAt: DateTime.now(),
        );
        try {
          await FirebaseFirestore.instanceFor(app: tempApp)
              .collection('users')
              .doc(workerUser.uid)
              .set(profile.toMap());
        } catch (_) {}
      }
      await tempAuth.signOut();
      return 'Akun login pekerja ($normalizedEmail) berhasil dibuat.';
    } catch (e) {
      debugPrint('[AuthService] Provision akun Firebase pekerja gagal: $e');
      return 'Data pekerja disimpan; login bisa lewat Google ($normalizedEmail).';
    } finally {
      if (tempApp != null) {
        try {
          await tempApp.delete();
        } catch (_) {}
      }
    }
  }

  // Ambil profil user dari Firestore (aman saat Firestore permission-denied)
  Future<AppUser> getUserProfile(String uid, {String? fallbackEmail}) async {
    await AdminRepository().ensureLoaded();
    final authEmail = (_auth.currentUser?.email ?? fallbackEmail ?? '').trim().toLowerCase();
    final resolvedRole = await _resolveRoleWithWhitelist(authEmail);

    final defaultUser = AppUser(
      uid: uid,
      fullName: _auth.currentUser?.displayName ?? 'Pengguna JoClean',
      email: authEmail,
      photoUrl: _auth.currentUser?.photoURL,
      role: resolvedRole,
      createdAt: DateTime.now(),
    );

    final profile = await _loadOrCreateProfile(uid: uid, fallbackUser: defaultUser);
    if (profile.role == UserRole.customer) {
      AdminRepository().upsertCustomerFromAuth(
        uid: profile.uid,
        fullName: profile.fullName,
        email: profile.email,
        phoneNumber: profile.phoneNumber,
        cityArea: profile.city,
      );
    }
    return profile;
  }

  Future<UserRole> _resolveRoleWithWhitelist(
    String email, {
    UserRole fallback = UserRole.customer,
  }) async {
    if (isAdminEmail(email)) return UserRole.admin;
    if (isCleanerEmail(email)) return UserRole.cleaner;
    if (_isFirebaseReady && email.isNotEmpty) {
      try {
        final inviteDoc =
            await _firestore.collection('cleaner_whitelist').doc(email).get();
        if (inviteDoc.exists) return UserRole.cleaner;
      } catch (_) {}
    }
    return AppUser.resolveRoleForEmail(email, requestedRole: fallback);
  }

  Future<AppUser> _loadOrCreateProfile({
    required String uid,
    required AppUser fallbackUser,
  }) async {
    try {
      final docRef = _firestore.collection('users').doc(uid);
      final doc = await docRef.get();

      if (doc.exists && doc.data() != null) {
        return await _resolveAndSyncProfile(
          docRef: docRef,
          rawData: doc.data()!,
          uid: uid,
          fallbackEmail: fallbackUser.email,
        );
      }

      await docRef.set(fallbackUser.toMap());
      return fallbackUser;
    } catch (e) {
      debugPrint('[AuthService] Bypass Firestore profil (pakai profil sesi): $e');
      return fallbackUser;
    }
  }

  Future<AppUser> _resolveAndSyncProfile({
    required DocumentReference<Map<String, dynamic>> docRef,
    required Map<String, dynamic> rawData,
    required String uid,
    required String fallbackEmail,
  }) async {
    final parsed = AppUser.fromMap(rawData, uid);
    final effectiveEmail = parsed.email.isNotEmpty ? parsed.email : fallbackEmail;
    final resolvedRole =
        await _resolveRoleWithWhitelist(effectiveEmail, fallback: parsed.role);
    if (rawData['role'] != resolvedRole.name) {
      try {
        await docRef.update({'role': resolvedRole.name});
      } catch (_) {}
    }
    return parsed.copyWith(email: effectiveEmail, role: resolvedRole);
  }

  // KELUAR / LOGOUT
  Future<void> signOut() async {
    if (!_isFirebaseReady) return;
    await Future.wait([
      _auth.signOut(),
      if (!kIsWeb && _googleSignInInstance != null)
        _googleSignInInstance!.signOut().catchError((_) => null),
    ]);
  }
}
