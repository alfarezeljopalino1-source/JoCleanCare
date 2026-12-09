import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import '../firebase_options.dart';
import '../models/admin_models.dart';
import '../models/app_user_model.dart';
import '../supabase_config.dart';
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

  AppUser? _activeSessionUser;

  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;

  bool get _isSupabaseReady {
    try {
      sb.Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  sb.SupabaseClient get _sb => sb.Supabase.instance.client;

  sb.User? get currentSupabaseUser {
    if (!_isSupabaseReady) return null;
    try {
      return _sb.auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  Stream<sb.AuthState> get supabaseAuthStateChanges {
    if (!_isSupabaseReady) return const Stream.empty();
    try {
      return _sb.auth.onAuthStateChange;
    } catch (_) {
      return const Stream.empty();
    }
  }

  // Stream current Firebase logged in user (legacy compat)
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

  String? get currentUserId =>
      currentSupabaseUser?.id ?? currentUser?.uid ?? _activeSessionUser?.uid;

  String? get currentUserEmail =>
      currentSupabaseUser?.email ??
      currentUser?.email ??
      _activeSessionUser?.email;

  String? get currentUserDisplayName {
    final sbMeta = currentSupabaseUser?.userMetadata;
    final sbName = (sbMeta?['full_name'] ?? sbMeta?['name'])?.toString();
    if (sbName != null && sbName.trim().isNotEmpty) return sbName.trim();
    final fbName = currentUser?.displayName;
    if (fbName != null && fbName.trim().isNotEmpty) return fbName.trim();
    final localName = _activeSessionUser?.fullName;
    if (localName != null && localName.trim().isNotEmpty) return localName.trim();
    return null;
  }

  bool get hasActiveCloudSession =>
      currentSupabaseUser != null || currentUser != null;

  bool get isCurrentUserAdmin => isAdminEmail(currentUserEmail);

  bool get isCurrentUserCleaner => isCleanerEmail(currentUserEmail);

  Future<AppUser?> getCurrentAppUser() async {
    final sbUser = currentSupabaseUser;
    if (sbUser != null) {
      return await _resolveSupabaseAppUser(sbUser);
    }
    final fbUser = currentUser;
    if (fbUser != null) {
      return await getUserProfile(fbUser.uid, fallbackEmail: fbUser.email);
    }
    return _activeSessionUser;
  }

  Future<AppUser> _resolveSupabaseAppUser(
    sb.User sbUser, {
    UserRole requestedRole = UserRole.customer,
  }) async {
    final email = (sbUser.email ?? '').trim().toLowerCase();
    final meta = sbUser.userMetadata ?? const <String, dynamic>{};
    String fullName = (meta['full_name'] ?? meta['name'] ?? '').toString().trim();
    String phone = (meta['phone_number'] ?? '').toString().trim();
    String city = (meta['city_area'] ?? 'Sleman, DI Yogyakarta').toString().trim();
    String? avatarUrl = (meta['avatar_url'] ?? meta['picture'])?.toString();
    UserRole role = await _resolveRoleWithWhitelist(email, fallback: requestedRole);

    try {
      final profileRow = await _sb
          .from('profiles')
          .select()
          .eq('id', sbUser.id)
          .maybeSingle();
      if (profileRow != null) {
        final dbName = (profileRow['full_name'] ?? '').toString().trim();
        if (dbName.isNotEmpty) fullName = dbName;
        final dbPhone = (profileRow['phone_number'] ?? '').toString().trim();
        if (dbPhone.isNotEmpty) phone = dbPhone;
        final dbCity = (profileRow['city_area'] ?? '').toString().trim();
        if (dbCity.isNotEmpty) city = dbCity;
        final dbRole = (profileRow['role'] ?? '').toString().trim().toLowerCase();
        if (isAdminEmail(email)) {
          role = UserRole.admin;
        } else if (dbRole == 'mitra' || dbRole == 'cleaner' || isCleanerEmail(email)) {
          role = UserRole.cleaner;
        }
      }
    } catch (e) {
      debugPrint('[AuthService] Query profiles Supabase dilewati: $e');
    }

    if (fullName.isEmpty) {
      fullName = email.contains('@') ? email.split('@').first : 'Pengguna JoClean';
    }

    final resolved = AppUser(
      uid: sbUser.id,
      fullName: fullName,
      email: email,
      phoneNumber: phone,
      city: city,
      photoUrl: avatarUrl,
      role: role,
      createdAt: DateTime.now(),
    );
    _activeSessionUser = resolved;

    if (resolved.role == UserRole.customer && email.isNotEmpty) {
      AdminRepository().upsertCustomerFromAuth(
        uid: resolved.uid,
        fullName: resolved.fullName,
        email: resolved.email,
        phoneNumber: resolved.phoneNumber,
        cityArea: resolved.city,
      );
    }
    return resolved;
  }

  // 1. DAFTAR AKUN BARU PELANGGAN (Supabase Auth -> Firebase -> Lokal Fallback)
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

    if (_isSupabaseReady) {
      try {
        final resolvedRole = await _resolveRoleWithWhitelist(normalizedEmail);
        final res = await _sb.auth.signUp(
          email: normalizedEmail,
          password: password,
          data: {
            'full_name': fullName.trim(),
            'phone_number': effectivePhone,
            'city_area': city.trim(),
            'role': resolvedRole == UserRole.cleaner ? 'mitra' : 'customer',
          },
        );
        final sbUser = res.user;
        if (sbUser != null) {
          final appUser = AppUser(
            uid: sbUser.id,
            fullName: fullName.trim(),
            email: normalizedEmail,
            phoneNumber: effectivePhone,
            city: city.trim(),
            role: resolvedRole,
            createdAt: DateTime.now(),
          );
          _activeSessionUser = appUser;
          if (resolvedRole == UserRole.customer) {
            AdminRepository().upsertCustomerFromAuth(
              uid: appUser.uid,
              fullName: appUser.fullName,
              email: appUser.email,
              phoneNumber: appUser.phoneNumber,
              cityArea: appUser.city,
            );
          }
          return appUser;
        }
      } on sb.AuthException catch (e) {
        final msg = e.message.toLowerCase();
        if (msg.contains('already registered') || msg.contains('already exists')) {
          throw Exception('Email ini sudah terdaftar sebelumnya. Silakan langsung masuk ke akun Anda.');
        }
        throw Exception('Pendaftaran Supabase gagal: ${e.message}');
      }
    }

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
      _activeSessionUser = localUser;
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

    // Legacy Firebase fallback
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
    _activeSessionUser = newUser;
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

  // 1B. PENDAFTARAN MANDIRI CALON MITRA ALA GOPARTNER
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

    if (_isSupabaseReady) {
      try {
        final res = await _sb.auth.signUp(
          email: normalizedEmail,
          password: password,
          data: {
            'full_name': fullName.trim(),
            'phone_number': effectivePhone,
            'city_area': zoneDetail.trim().isEmpty ? subCluster.label : zoneDetail.trim(),
            'role': 'mitra',
          },
        );
        final profile = AppUser(
          uid: res.user?.id ?? applicant.profile.id,
          fullName: fullName.trim(),
          email: normalizedEmail,
          phoneNumber: effectivePhone,
          city: zoneDetail.trim().isEmpty ? subCluster.label : zoneDetail.trim(),
          role: UserRole.cleaner,
          createdAt: DateTime.now(),
        );
        _activeSessionUser = profile;
        return profile;
      } on sb.AuthException catch (e) {
        debugPrint('[AuthService] Supabase signup mitra dilewati: ${e.message}');
      }
    }

    if (!_isFirebaseReady) {
      final profile = AppUser(
        uid: applicant.profile.id,
        fullName: fullName.trim(),
        email: normalizedEmail,
        phoneNumber: effectivePhone,
        city: zoneDetail.trim().isEmpty ? subCluster.label : zoneDetail.trim(),
        role: UserRole.cleaner,
        createdAt: DateTime.now(),
      );
      _activeSessionUser = profile;
      return profile;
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
    _activeSessionUser = profile;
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

    if (_isSupabaseReady) {
      try {
        final res = await _sb.auth.signInWithPassword(
          email: normalizedEmail,
          password: password,
        );
        final sbUser = res.user;
        if (sbUser == null) {
          throw Exception('Pengguna tidak ditemukan.');
        }
        return await _resolveSupabaseAppUser(sbUser);
      } on sb.AuthException catch (e) {
        final msg = e.message.toLowerCase();
        if (msg.contains('invalid login credentials')) {
          throw Exception('Email atau kata sandi salah. Silakan periksa kembali.');
        }
        if (msg.contains('email not confirmed')) {
          throw Exception('Email belum dikonfirmasi. Cek inbox Anda, atau login cepat dengan Google.');
        }
        throw Exception('Login gagal: ${e.message}');
      }
    }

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
      _activeSessionUser = localUser;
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

  // 2B. KIRIM TAUTAN RESET KATA SANDI
  Future<String> sendPasswordReset(String identifier) async {
    await AdminRepository().ensureLoaded();
    final email = resolveSignInIdentifierToEmail(identifier);
    if (_isSupabaseReady) {
      await _sb.auth.resetPasswordForEmail(email);
      return email;
    }
    if (!_isFirebaseReady) {
      throw Exception('Fitur reset kata sandi memerlukan konfigurasi Supabase atau Firebase aktif.');
    }
    await _auth.sendPasswordResetEmail(email: email);
    return email;
  }

  // 3. MASUK / DAFTAR MENGGUNAKAN GOOGLE (SUPABASE GOOGLE OAUTH + PKCE DEEP LINK)
  Future<AppUser> signInWithGoogle() async {
    await AdminRepository().ensureLoaded();

    if (_isSupabaseReady) {
      final completer = Completer<sb.User>();
      final sub = _sb.auth.onAuthStateChange.listen((data) {
        if ((data.event == sb.AuthChangeEvent.signedIn ||
                data.event == sb.AuthChangeEvent.tokenRefreshed) &&
            data.session?.user != null &&
            !completer.isCompleted) {
          completer.complete(data.session!.user);
        }
      });

      try {
        final launched = await _sb.auth.signInWithOAuth(
          sb.OAuthProvider.google,
          redirectTo: kIsWeb ? Uri.base.origin : SupabaseConfig.androidRedirectUri,
          authScreenLaunchMode: sb.LaunchMode.externalApplication,
          queryParams: const {'prompt': 'select_account'},
        );
        if (!launched) {
          throw Exception('Gagal membuka halaman login Google di browser.');
        }

        final existing = _sb.auth.currentUser;
        final sbUser = existing ??
            await completer.future.timeout(
              const Duration(minutes: 2),
              onTimeout: () => throw Exception('Login Google dibatalkan atau waktu tunggu habis.'),
            );
        return await _resolveSupabaseAppUser(sbUser);
      } on sb.AuthException catch (e) {
        final lower = e.message.toLowerCase();
        if (lower.contains('not enabled') || lower.contains('unsupported provider')) {
          throw Exception(
            'Google Login di Supabase belum aktif. Aktifkan di Supabase Dashboard -> Authentication -> Providers -> Google.',
          );
        }
        throw Exception('Login Google gagal: ${e.message}');
      } finally {
        await sub.cancel();
      }
    }

    if (!_isFirebaseReady) {
      throw Exception(
        'Login Google membutuhkan konfigurasi Supabase atau Firebase aktif. Silakan masuk dengan Email atau Daftar.',
      );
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
    _activeSessionUser = resolvedProfile;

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
    required String phoneNumber,
    required String city,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) return null;

    if (_isFirebaseReady) {
      try {
        await _firestore.collection('cleaner_whitelist').doc(cleanEmail).set({
          'email': cleanEmail,
          'fullName': fullName,
          'role': UserRole.cleaner.name,
          'createdAt': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        debugPrint('[AuthService] Gagal tulis cleaner_whitelist Firestore: $e');
      }

      FirebaseApp? tempApp;
      try {
        tempApp = await Firebase.initializeApp(
          name: 'worker-provision-${DateTime.now().millisecondsSinceEpoch}',
          options: DefaultFirebaseOptions.currentPlatform,
        );
        final tempAuth = FirebaseAuth.instanceFor(app: tempApp);
        final cred = await tempAuth.createUserWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        final workerUser = cred.user;
        if (workerUser != null) {
          await workerUser.updateDisplayName(fullName);
          final profile = AppUser(
            uid: workerUser.uid,
            fullName: fullName,
            email: cleanEmail,
            phoneNumber: phoneNumber,
            city: city,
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
        return null;
      } catch (e) {
        debugPrint('[AuthService] Provision akun Firebase pekerja gagal: $e');
        return e.toString();
      } finally {
        if (tempApp != null) {
          await tempApp.delete();
        }
      }
    }

    return null;
  }

  // Ambil atau Sinkron Profil Pengguna dari Firestore + Enforce Role
  Future<AppUser> getUserProfile(String uid, {String? fallbackEmail}) async {
    final sbUser = currentSupabaseUser;
    if (sbUser != null && sbUser.id == uid) {
      return await _resolveSupabaseAppUser(sbUser);
    }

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
    _activeSessionUser = profile;
    if (profile.role == UserRole.customer && profile.email.isNotEmpty) {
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
    if (!_isFirebaseReady) return fallbackUser;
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
    _activeSessionUser = null;
    if (_isSupabaseReady) {
      try {
        await _sb.auth.signOut();
      } catch (_) {}
    }
    if (_isFirebaseReady) {
      await Future.wait([
        _auth.signOut(),
        if (!kIsWeb && _googleSignInInstance != null)
          _googleSignInInstance!.signOut().catchError((_) => null),
      ]);
    }
  }
}
