import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/yard_model.dart';
import '../models/crop_model.dart';
import '../models/price_history_model.dart';
import '../models/shop_model.dart';
import '../models/user_model.dart';
import '../data/mock_data.dart';
import '../resources/resources.dart';

// Global app state, Firebase Firestore sync and data management
class AppState extends ChangeNotifier {
  static final AppState _instance = AppState._internal();
  factory AppState() => _instance;
  AppState._internal() {
    _initData();
  }

  static const String superAdminEmail = 'hdobariya343@rku.ac.in';
  final Set<String> _adminEmails = {superAdminEmail};
  final Map<String, String> _adminPasswords = {};

  bool _isLoggedIn = true;
  bool _isAdminMode = false;
  bool _isAdminPreviewMode = false;
  String _selectedDate = AppConstants.defaultSelectedDate;
  String _selectedYardId = 'rajkot';
  String _searchQuery = '';
  
  // Filter settings
  String _sortBy = AppConstants.defaultSortBy;
  Set<String> _selectedYardsFilter = Set.from(AppConstants.defaultYardFilter);

  UserModel _currentUser = UserModel(
    id: AppConstants.defaultUserId,
    name: AppConstants.defaultUserName,
    phoneNumber: AppConstants.defaultUserPhone,
    email: AppConstants.defaultUserEmail,
  );

  List<YardModel> _yards = [];
  List<CropRate> _crops = [];
  List<ShopModel> _shops = [];
  List<UserModel> _users = [];
  final List<String> _alerts = List.from(AppConstants.defaultAlerts);

  bool get isLoggedIn => _isLoggedIn;
  bool get isAdminMode => _isAdminMode;
  bool get isAdminPreviewMode => _isAdminPreviewMode;
  bool get canSwitchToAdmin => _isAdminMode || _isAdminPreviewMode || isAdminEmail(_currentUser.email);
  String get selectedDate => _selectedDate;
  String get selectedYardId => _selectedYardId;
  String get searchQuery => _searchQuery;
  String get sortBy => _sortBy;
  Set<String> get selectedYardsFilter => _selectedYardsFilter;
  UserModel get currentUser => _currentUser;
  List<String> get adminEmails => _adminEmails.toList();

  void setAdminPreviewMode(bool value) {
    _isAdminPreviewMode = value;
    notifyListeners();
  }

  bool verifyAdminPassword(String email, String password) {
    final clean = email.trim().toLowerCase();
    if (!isAdminEmail(clean)) return false;
    final stored = _adminPasswords[clean];
    if (stored != null && stored.isNotEmpty) {
      return stored == password;
    }
    // If no custom password was set yet, allow any non-empty password for authorized admins
    return password.isNotEmpty;
  }

  List<YardModel> get yards => List.unmodifiable(_yards);
  List<CropRate> get crops => List.unmodifiable(_crops);
  List<ShopModel> get shops => List.unmodifiable(_shops);
  List<UserModel> get users => List.unmodifiable(_users);
  List<String> get alerts => List.unmodifiable(_alerts);

  static List<UserModel> deduplicateUserList(Iterable<UserModel> input) {
    final List<UserModel> result = [];
    for (var u in input) {
      final emailKey = u.email.trim().toLowerCase();
      final idKey = u.id.trim();

      final existingIndex = result.indexWhere((existing) {
        if (emailKey.isNotEmpty && existing.email.trim().toLowerCase() == emailKey) {
          return true;
        }
        if (idKey.isNotEmpty && existing.id.trim() == idKey) {
          return true;
        }
        return false;
      });

      if (existingIndex != -1) {
        final cur = result[existingIndex];
        result[existingIndex] = UserModel(
          id: (cur.id.isNotEmpty && !cur.id.startsWith('user_')) ? cur.id : (idKey.isNotEmpty ? idKey : cur.id),
          name: (cur.name.isNotEmpty && cur.name != 'User') ? cur.name : u.name,
          phoneNumber: cur.phoneNumber.isNotEmpty ? cur.phoneNumber : u.phoneNumber,
          email: cur.email.isNotEmpty ? cur.email : u.email,
          role: cur.role == 'admin' || u.role == 'admin' ? 'admin' : cur.role,
          isActive: u.isActive,
          isBlocked: u.isBlocked,
        );
      } else {
        result.add(u);
      }
    }
    return result;
  }

  void setUsers(List<UserModel> users) {
    _users = deduplicateUserList(users);
    _saveUsersToPreferences();
    notifyListeners();
  }

  YardModel get currentYard {
    return _yards.firstWhere(
      (y) => y.id == _selectedYardId,
      orElse: () => _yards.isNotEmpty ? _yards.first : MockData.getYards().first,
    );
  }

  void selectYard(String yardId) {
    if (_selectedYardId != yardId) {
      _selectedYardId = yardId;
      notifyListeners();
    }
  }

  List<CropRate> get cropsForSelectedYard => getCropsForYard(_selectedYardId);

  List<CropRate> getCropsForYard(String yardId) {
    final list = _crops.where((c) => c.yardId == yardId).toList();
    if (list.isNotEmpty) return list;
    return _crops
        .where((c) => c.yardId == 'rajkot')
        .map((c) => c.copyWith(
              id: '${yardId}_${c.name.toLowerCase()}',
              yardId: yardId,
            ))
        .toList();
  }

  List<CropRate> getRiseCropsForYard(String yardId) {
    final list = getCropsForYard(yardId).where((c) => c.isRise).toList();
    list.sort((a, b) => b.changePercentage.compareTo(a.changePercentage));
    return list;
  }

  List<CropRate> getFallCropsForYard(String yardId) {
    final list = getCropsForYard(yardId).where((c) => !c.isRise).toList();
    list.sort((a, b) => b.changePercentage.compareTo(a.changePercentage));
    return list;
  }

  List<ShopModel> get shopsForSelectedYard => getShopsForYard(_selectedYardId);

  List<ShopModel> getShopsForYard(String yardId) {
    return _shops.where((s) => s.yardId == yardId).toList();
  }

  int get totalUsersCount => _users.length;
  int get activeYardsCount =>
      _yards.length > 4 ? _yards.length : AppConstants.minActiveYardsCount;

  bool isAdminEmail(String? email) {
    if (email == null) return false;
    final clean = email.trim().toLowerCase();
    return clean == superAdminEmail.toLowerCase() || _adminEmails.contains(clean);
  }

  void _initData() {
    _yards = MockData.getYards();
    _crops = MockData.getCrops();
    _shops = MockData.getShops();
    _users = [];
    _loadFromPreferences();
    _syncWithFirebase();
  }

  // Sync and real-time listeners with Firebase Firestore
  Future<void> _syncWithFirebase() async {
    try {
      final firestore = FirebaseFirestore.instance;

      // 1. Sync Admins
      try {
        await firestore.collection('admins').doc(superAdminEmail.toLowerCase()).set({
          'email': superAdminEmail.toLowerCase(),
          'role': 'super_admin',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Firestore super admin write: $e');
      }

      firestore.collection('admins').snapshots().listen((snap) {
        for (var doc in snap.docs) {
          final data = doc.data();
          final email = (data['email'] ?? doc.id).toString().trim().toLowerCase();
          if (email.isNotEmpty && email.contains('@')) {
            _adminEmails.add(email);
          }
        }
        _saveAdminsToPreferences();
        notifyListeners();
      }, onError: (e) {
        debugPrint('Firestore admins snapshot error: $e');
      });

      // 2. Sync Crops
      firestore.collection('crops').snapshots().listen((snap) {
        if (snap.docs.isEmpty) {
          // Seed initial crops into Firestore
          for (var c in _crops) {
            firestore.collection('crops').doc(c.id).set(c.toMap(), SetOptions(merge: true));
          }
        } else {
          final List<CropRate> remoteCrops = [];
          for (var doc in snap.docs) {
            final data = doc.data();
            remoteCrops.add(CropRate.fromMap(data, docId: doc.id));
          }
          if (remoteCrops.isNotEmpty) {
            for (var remote in remoteCrops) {
              final idx = _crops.indexWhere((c) =>
                  c.id == remote.id ||
                  (c.name.toLowerCase() == remote.name.toLowerCase() && c.yardId == remote.yardId));
              if (idx != -1) {
                _crops[idx] = remote;
              } else {
                _crops.add(remote);
              }
            }
            _saveCropsToPreferences();
            notifyListeners();
          }
        }
      }, onError: (_) {});

      // 3. Sync Yards
      firestore.collection('yards').snapshots().listen((snap) {
        if (snap.docs.isEmpty) {
          for (var y in _yards) {
            firestore.collection('yards').doc(y.id).set({
              'id': y.id,
              'name': y.name,
              'city': y.city,
              'address': y.address,
              'contactNumber': y.contactNumber,
              'totalShops': y.totalShops,
              'establishedYear': y.establishedYear,
              'imageAsset': y.imageAsset,
            });
          }
        } else {
          final List<YardModel> remoteYards = [];
          for (var doc in snap.docs) {
            final data = doc.data();
            remoteYards.add(YardModel(
              id: data['id'] ?? doc.id,
              name: data['name'] ?? '',
              city: data['city'] ?? '',
              address: data['address'] ?? '',
              contactNumber: data['contactNumber'] ?? '',
              totalShops: data['totalShops'] ?? '',
              establishedYear: data['establishedYear'] ?? '2000',
              imageAsset: data['imageAsset'] ?? 'assets/images/yard_rajkot.png',
            ));
          }
          if (remoteYards.isNotEmpty) {
            _yards = remoteYards;
            notifyListeners();
          }
        }
      }, onError: (_) {});

      // 4. Sync Shops
      firestore.collection('shops').snapshots().listen((snap) {
        if (snap.docs.isEmpty) {
          for (var s in _shops) {
            firestore.collection('shops').doc(s.id).set({
              'id': s.id,
              'number': s.number,
              'name': s.name,
              'phoneNumber': s.phoneNumber,
              'yardId': s.yardId,
            });
          }
        } else {
          final List<ShopModel> remoteShops = [];
          for (var doc in snap.docs) {
            final data = doc.data();
            remoteShops.add(ShopModel(
              id: data['id'] ?? doc.id,
              number: (data['number'] as num?)?.toInt() ?? 1,
              name: data['name'] ?? '',
              phoneNumber: data['phoneNumber'] ?? '',
              yardId: data['yardId'] ?? 'rajkot',
            ));
          }
          if (remoteShops.isNotEmpty) {
            _shops = remoteShops;
            notifyListeners();
          }
        }
      }, onError: (_) {});

      // 5. Sync Alerts
      firestore.collection('alerts').orderBy('createdAt', descending: true).snapshots().listen((snap) {
        if (snap.docs.isNotEmpty) {
          _alerts.clear();
          for (var doc in snap.docs) {
            final msg = doc.data()['message']?.toString();
            if (msg != null && msg.isNotEmpty) {
              _alerts.add(msg);
            }
          }
          notifyListeners();
        }
      }, onError: (_) {});

      // 6. Sync Registered Users from Firestore (Real users only - supports 'users' and 'Users' collections)
      void handleUserSnap(QuerySnapshot<Map<String, dynamic>> snap) {
        final List<UserModel> remoteUsers = [];
        for (var doc in snap.docs) {
          final data = doc.data();
          remoteUsers.add(UserModel.fromMap(data, docId: doc.id));
        }
        if (remoteUsers.isNotEmpty) {
          _users = deduplicateUserList([..._users, ...remoteUsers]);
          _saveUsersToPreferences();
          notifyListeners();
        }
      }

      firestore.collection('users').snapshots().listen(handleUserSnap, onError: (_) {});
      firestore.collection('Users').snapshots().listen(handleUserSnap, onError: (_) {});
    } catch (_) {}
  }

  Future<void> _loadFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isLoggedIn = prefs.getBool(AppConstants.prefIsLoggedIn) ?? false;
      _isAdminMode = prefs.getBool(AppConstants.prefIsAdminMode) ?? false;
      final savedName = prefs.getString(AppConstants.prefUserName);
      if (savedName != null && savedName.isNotEmpty) {
        _currentUser = UserModel(
          id: prefs.getString('pref_user_id') ?? AppConstants.defaultUserId,
          name: savedName,
          phoneNumber: prefs.getString(AppConstants.prefUserPhone) ?? '',
          email: prefs.getString(AppConstants.prefUserEmail) ?? '',
        );
      }
      final savedUsersJson = prefs.getString('saved_real_users');
      if (savedUsersJson != null && savedUsersJson.isNotEmpty) {
        try {
          final List decoded = jsonDecode(savedUsersJson);
          final loaded = decoded
              .map((m) => UserModel.fromMap(Map<String, dynamic>.from(m)))
              .toList();
          if (loaded.isNotEmpty) {
            _users = loaded;
          }
        } catch (_) {}
      }
      final savedCropsJson = prefs.getString('saved_crops');
      if (savedCropsJson != null && savedCropsJson.isNotEmpty) {
        try {
          final List decoded = jsonDecode(savedCropsJson);
          final loaded = decoded
              .map((m) => CropRate.fromMap(Map<String, dynamic>.from(m)))
              .toList();
          if (loaded.isNotEmpty) {
            _crops = loaded;
          }
        } catch (_) {}
      }
      final savedYardsJson = prefs.getString('saved_yards');
      if (savedYardsJson != null && savedYardsJson.isNotEmpty) {
        try {
          final List decoded = jsonDecode(savedYardsJson);
          final loaded = decoded.map((m) => YardModel(
            id: m['id'] ?? '',
            name: m['name'] ?? '',
            city: m['city'] ?? '',
            address: m['address'] ?? '',
            contactNumber: m['contactNumber'] ?? '',
            totalShops: m['totalShops'] ?? '',
            establishedYear: m['establishedYear'] ?? '2000',
            imageAsset: m['imageAsset'] ?? 'assets/images/yard_rajkot.png',
          )).toList();
          if (loaded.isNotEmpty) {
            _yards = loaded;
          }
        } catch (_) {}
      }
      final savedShopsJson = prefs.getString('saved_shops');
      if (savedShopsJson != null && savedShopsJson.isNotEmpty) {
        try {
          final List decoded = jsonDecode(savedShopsJson);
          final loaded = decoded.map((m) => ShopModel(
            id: m['id'] ?? '',
            number: (m['number'] as num?)?.toInt() ?? 1,
            name: m['name'] ?? '',
            phoneNumber: m['phoneNumber'] ?? '',
            yardId: m['yardId'] ?? 'rajkot',
          )).toList();
          if (loaded.isNotEmpty) {
            _shops = loaded;
          }
        } catch (_) {}
      }
      final savedAdmins = prefs.getStringList('saved_admin_emails');
      if (savedAdmins != null) {
        for (var e in savedAdmins) {
          final c = e.trim().toLowerCase();
          if (c.isNotEmpty) _adminEmails.add(c);
        }
      }
      final savedPassJson = prefs.getString('saved_admin_passwords');
      if (savedPassJson != null) {
        try {
          final Map<String, dynamic> decoded = jsonDecode(savedPassJson);
          decoded.forEach((k, v) {
            _adminPasswords[k.toLowerCase()] = v.toString();
          });
        } catch (_) {}
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveUsersToPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _users.map((u) => u.toMap()).toList();
      await prefs.setString('saved_real_users', jsonEncode(list));
    } catch (_) {}
  }

  Future<void> _saveCropsToPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _crops.map((c) => c.toMap()).toList();
      await prefs.setString('saved_crops', jsonEncode(list));
    } catch (_) {}
  }

  Future<void> _saveYardsToPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _yards.map((y) => {
        'id': y.id,
        'name': y.name,
        'city': y.city,
        'address': y.address,
        'contactNumber': y.contactNumber,
        'totalShops': y.totalShops,
        'establishedYear': y.establishedYear,
        'imageAsset': y.imageAsset,
      }).toList();
      await prefs.setString('saved_yards', jsonEncode(list));
    } catch (_) {}
  }

  Future<void> _saveShopsToPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _shops.map((s) => {
        'id': s.id,
        'number': s.number,
        'name': s.name,
        'phoneNumber': s.phoneNumber,
        'yardId': s.yardId,
      }).toList();
      await prefs.setString('saved_shops', jsonEncode(list));
    } catch (_) {}
  }

  Future<void> ensureUserInFirestore(UserModel user) async {
    try {
      final cleanEmail = user.email.trim().toLowerCase();
      if (cleanEmail.isEmpty) return;
      final docId = user.id.isNotEmpty && !user.id.startsWith('user_')
          ? user.id
          : cleanEmail.replaceAll('.', '_');
      final data = {
        'uid': docId,
        'id': docId,
        'name': user.name,
        'displayName': user.name,
        'email': cleanEmail,
        'phone': user.phoneNumber,
        'phoneNumber': user.phoneNumber,
        'role': isAdminEmail(cleanEmail) ? 'admin' : user.role,
        'isActive': user.isActive,
        'isBlocked': user.isBlocked,
        'lastLoginAt': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance.collection('users').doc(docId).set(data, SetOptions(merge: true));
      debugPrint('ensureUserInFirestore: synced ${user.name} ($cleanEmail) to Firestore');
    } catch (e) {
      debugPrint('ensureUserInFirestore error: $e');
    }
  }

  Future<void> _saveAdminsToPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('saved_admin_emails', _adminEmails.toList());
      await prefs.setString('saved_admin_passwords', jsonEncode(_adminPasswords));
    } catch (_) {}
  }

  Future<void> _saveAuthToPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.prefIsLoggedIn, _isLoggedIn);
      await prefs.setBool(AppConstants.prefIsAdminMode, _isAdminMode);
      await prefs.setString(AppConstants.prefUserName, _currentUser.name);
      await prefs.setString(AppConstants.prefUserPhone, _currentUser.phoneNumber);
      await prefs.setString(AppConstants.prefUserEmail, _currentUser.email);
    } catch (_) {}
  }

  void setAdminMode(bool admin) {
    _isAdminMode = admin;
    _saveAuthToPreferences();
    notifyListeners();
  }

  void setSelectedDate(String date) {
    _selectedDate = date;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterSort({required String sortBy, required Set<String> yards}) {
    _sortBy = sortBy;
    _selectedYardsFilter = Set.from(yards);
    notifyListeners();
  }

  void clearFilters() {
    _sortBy = AppConstants.defaultSortBy;
    _selectedYardsFilter = Set.from(AppConstants.defaultYardFilter);
    notifyListeners();
  }

  Future<void> login({
    required String email,
    required String password,
    String? uid,
  }) async {
    _isLoggedIn = true;
    final cleanEmail = email.trim().toLowerCase();
    if (isAdminEmail(cleanEmail)) {
      _isAdminMode = true;
    }

    UserModel? matchedUser;
    try {
      DocumentSnapshot<Map<String, dynamic>>? docSnap;
      if (uid != null && uid.isNotEmpty) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        if (doc.exists) docSnap = doc;
      }
      if (docSnap == null) {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .where('email', isEqualTo: cleanEmail)
            .limit(1)
            .get();
        if (snap.docs.isNotEmpty) {
          docSnap = snap.docs.first;
        }
      }

      if (docSnap != null && docSnap.exists && docSnap.data() != null) {
        final d = docSnap.data()!;
        final String firstName = d['firstName']?.toString() ?? '';
        final String lastName = d['lastName']?.toString() ?? '';
        String displayName = d['name']?.toString() ?? '';
        if (displayName.isEmpty && (firstName.isNotEmpty || lastName.isNotEmpty)) {
          displayName = '$firstName $lastName'.trim();
        }
        if (displayName.isEmpty && FirebaseAuth.instance.currentUser?.displayName != null && FirebaseAuth.instance.currentUser!.displayName!.isNotEmpty) {
          displayName = FirebaseAuth.instance.currentUser!.displayName!;
        }
        if (displayName.isEmpty) {
          displayName = cleanEmail.split('@').first;
        }

        matchedUser = UserModel(
          id: d['uid']?.toString() ?? docSnap.id,
          name: displayName,
          phoneNumber: (d['phone'] ?? d['phoneNumber'])?.toString() ?? '',
          email: cleanEmail,
          role: d['role']?.toString() ?? (isAdminEmail(cleanEmail) ? 'admin' : 'farmer'),
          isActive: d['isActive'] as bool? ?? true,
          isBlocked: d['isBlocked'] as bool? ?? false,
        );
      }
    } catch (_) {}

    if (matchedUser == null) {
      final existingIdx = _users.indexWhere((u) => u.email.toLowerCase() == cleanEmail);
      if (existingIdx != -1) {
        matchedUser = _users[existingIdx];
      } else {
        final authUser = FirebaseAuth.instance.currentUser;
        final authName = authUser?.displayName;
        matchedUser = UserModel(
          id: uid ?? 'user_${DateTime.now().millisecondsSinceEpoch}',
          name: authName != null && authName.isNotEmpty
              ? authName
              : (_currentUser.name.isNotEmpty && _currentUser.email.toLowerCase() == cleanEmail
                  ? _currentUser.name
                  : cleanEmail.split('@').first),
          phoneNumber: authUser?.phoneNumber ?? (_currentUser.phoneNumber.isNotEmpty ? _currentUser.phoneNumber : ''),
          email: cleanEmail,
          role: isAdminEmail(cleanEmail) ? 'admin' : 'farmer',
          isActive: true,
          isBlocked: false,
        );
      }
    }

    _currentUser = matchedUser;
    final idx = _users.indexWhere((u) => u.email.toLowerCase() == cleanEmail || u.id == matchedUser!.id);
    if (idx != -1) {
      _users[idx] = matchedUser;
    } else {
      _users.add(matchedUser);
    }

    _saveUsersToPreferences();
    _saveAuthToPreferences();
    ensureUserInFirestore(matchedUser);
    notifyListeners();
  }

  void recordRegisteredUser({
    required String name,
    required String phone,
    required String email,
    String? uid,
  }) {
    final cleanEmail = email.trim().toLowerCase();
    final newUser = UserModel(
      id: uid ?? 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      phoneNumber: phone,
      email: cleanEmail,
      role: isAdminEmail(cleanEmail) ? 'admin' : 'farmer',
      isActive: true,
      isBlocked: false,
    );
    final existingIdx = _users.indexWhere((u) => u.email.toLowerCase() == cleanEmail || u.id == newUser.id);
    if (existingIdx != -1) {
      _users[existingIdx] = newUser;
    } else {
      _users.add(newUser);
    }
    _saveUsersToPreferences();
    ensureUserInFirestore(newUser);
    notifyListeners();
  }

  Future<bool> updateProfile({
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    final cleanFirst = firstName.trim();
    final cleanLast = lastName.trim();
    final cleanFullName = '$cleanFirst $cleanLast'.trim();
    final cleanPhone = phone.trim();
    final user = FirebaseAuth.instance.currentUser;
    final email = _currentUser.email.trim().toLowerCase();
    final uid = user?.uid ?? _currentUser.id;

    // 1. Update Firebase Auth displayName
    if (user != null) {
      try {
        await user.updateDisplayName(cleanFullName);
      } catch (_) {}
    }

    // 2. Update Firestore users collection (by uid & email fallback)
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'uid': uid,
        'name': cleanFullName,
        'firstName': cleanFirst,
        'lastName': cleanLast,
        'phone': cleanPhone,
        'email': email,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      try {
        final query = await FirebaseFirestore.instance
            .collection('users')
            .where('email', isEqualTo: email)
            .limit(1)
            .get();
        if (query.docs.isNotEmpty) {
          await query.docs.first.reference.update({
            'name': cleanFullName,
            'firstName': cleanFirst,
            'lastName': cleanLast,
            'phone': cleanPhone,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      } catch (_) {}
    }

    // 3. Update current user in AppState
    _currentUser = UserModel(
      id: uid,
      name: cleanFullName,
      phoneNumber: cleanPhone,
      email: _currentUser.email,
      role: _currentUser.role,
      isActive: _currentUser.isActive,
      isBlocked: _currentUser.isBlocked,
    );

    // 4. Update in _users list
    final idx = _users.indexWhere((u) => u.id == uid || u.email.toLowerCase() == email);
    if (idx != -1) {
      _users[idx] = _currentUser;
    } else {
      _users.add(_currentUser);
    }

    // 5. Save to local storage
    await _saveUsersToPreferences();
    await _saveAuthToPreferences();

    notifyListeners();
    return true;
  }

  void signup({
    required String name,
    required String phone,
    required String email,
    required String password,
    String? uid,
  }) {
    _isLoggedIn = true;
    final cleanEmail = email.trim().toLowerCase();
    if (isAdminEmail(cleanEmail)) {
      _isAdminMode = true;
    }
    final newUser = UserModel(
      id: uid ?? 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      phoneNumber: phone,
      email: cleanEmail,
      role: isAdminEmail(cleanEmail) ? 'admin' : 'farmer',
      isActive: true,
      isBlocked: false,
    );
    _currentUser = newUser;
    final existingIdx = _users.indexWhere((u) => u.email.toLowerCase() == cleanEmail || u.id == newUser.id);
    if (existingIdx != -1) {
      _users[existingIdx] = newUser;
    } else {
      _users.add(newUser);
    }
    _saveUsersToPreferences();
    _saveAuthToPreferences();
    ensureUserInFirestore(newUser);
    notifyListeners();
  }

  void logout() {
    _isLoggedIn = false;
    _isAdminMode = false;
    _saveAuthToPreferences();
    notifyListeners();
  }

  void logoutAdmin() {
    _isAdminMode = false;
    _saveAuthToPreferences();
    notifyListeners();
  }

  // ── Password Management ───────────────────────────────────────────────────────
  Future<bool> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = _currentUser.email.trim().toLowerCase();

    if (user != null && user.email != null) {
      try {
        final cred = EmailAuthProvider.credential(
          email: user.email!,
          password: currentPassword,
        );
        await user.reauthenticateWithCredential(cred);
        await user.updatePassword(newPassword);
      } catch (_) {
        try {
          await user.updatePassword(newPassword);
        } catch (_) {}
      }
    }

    if (isAdminEmail(email)) {
      _adminPasswords[email] = newPassword;
      await _saveAdminsToPreferences();
      try {
        await FirebaseFirestore.instance.collection('admins').doc(email).set({
          'password': newPassword,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_password_$email', newPassword);
      if (_currentUser.phoneNumber.isNotEmpty) {
        await prefs.setString('user_password_${_currentUser.phoneNumber}', newPassword);
      }
    } catch (_) {}

    notifyListeners();
    return true;
  }

  Future<bool> resetPasswordForPhoneOrEmail(String identifier, String newPassword) async {
    final clean = identifier.trim().toLowerCase();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await user.updatePassword(newPassword);
      } catch (_) {}
    }

    if (isAdminEmail(clean)) {
      _adminPasswords[clean] = newPassword;
      await _saveAdminsToPreferences();
      try {
        await FirebaseFirestore.instance.collection('admins').doc(clean).set({
          'password': newPassword,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_password_$clean', newPassword);
    } catch (_) {}

    notifyListeners();
    return true;
  }

  // ── Admin Management ──────────────────────────────────────────────────────────
  Future<bool> addAdmin(String email, {String? password}) async {
    final clean = email.trim().toLowerCase();
    if (clean.isEmpty) return false;

    _adminEmails.add(clean);
    if (password != null && password.trim().isNotEmpty) {
      _adminPasswords[clean] = password.trim();
    }
    await _saveAdminsToPreferences();
    notifyListeners();

    try {
      final firestore = FirebaseFirestore.instance;
      final docData = <String, dynamic>{
        'email': clean,
        'role': 'admin',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (password != null && password.trim().isNotEmpty) {
        docData['password'] = password.trim();
      }

      // Write document with clean email as ID
      await firestore.collection('admins').doc(clean).set(docData, SetOptions(merge: true));

      // Also ensure super admin exists in Firestore
      await firestore.collection('admins').doc(superAdminEmail.toLowerCase()).set({
        'email': superAdminEmail.toLowerCase(),
        'role': 'super_admin',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Try creating account in Firebase Auth if password was provided and valid
      if (password != null && password.trim().length >= 6) {
        try {
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: clean,
            password: password.trim(),
          );
        } catch (_) {}
      }

      debugPrint('Admin $clean successfully stored in Firebase collection "admins"');
      return true;
    } catch (e) {
      debugPrint('Firebase addAdmin error: $e');
      return false;
    }
  }

  Future<bool> removeAdmin(String email) async {
    final clean = email.trim().toLowerCase();
    if (clean == superAdminEmail.toLowerCase()) return false;

    _adminEmails.remove(clean);
    await _saveAdminsToPreferences();
    notifyListeners();

    try {
      final firestore = FirebaseFirestore.instance;
      await firestore.collection('admins').doc(clean).delete();
      if (clean.contains('.')) {
        await firestore.collection('admins').doc(clean.replaceAll('.', '_')).delete();
      }
      debugPrint('Admin $clean removed from Firebase collection "admins"');
      return true;
    } catch (e) {
      debugPrint('Firebase removeAdmin error: $e');
      return false;
    }
  }

  static List<PriceHistoryRecord> _generateDefaultHistory(int min, int avg, int max) {
    final List<PriceHistoryRecord> list = [];
    final now = DateTime.now();
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final variations = [-25, -15, -30, -10, 5, -5, 0];
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateStr = '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
      final varAmount = variations[6 - i];
      list.add(PriceHistoryRecord(
        date: dateStr,
        minPrice: (min + varAmount).clamp(100, 999999),
        avgPrice: (avg + varAmount).clamp(100, 999999),
        maxPrice: (max + varAmount).clamp(100, 999999),
      ));
    }
    return list;
  }

  // ── Crop Operations ───────────────────────────────────────────────────────────
  Future<bool> addCrop(CropRate crop) async {
    final historyList = crop.history.isNotEmpty
        ? crop.history
        : _generateDefaultHistory(crop.minPrice, crop.avgPrice, crop.maxPrice);
    final cropToSave = crop.copyWith(history: historyList, gujaratiName: '');

    final idx = _crops.indexWhere((c) => c.id == cropToSave.id);
    if (idx != -1) {
      _crops[idx] = cropToSave;
    } else {
      _crops.add(cropToSave);
    }
    _saveCropsToPreferences();
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('crops').doc(cropToSave.id).set({
        'id': cropToSave.id,
        'yardId': cropToSave.yardId,
        'name': cropToSave.name,
        'gujaratiName': '',
        'imageAsset': cropToSave.imageAsset,
        'arrivalBags': cropToSave.arrivalBags,
        'totalQuantityKg': cropToSave.totalQuantityKg,
        'minPrice': cropToSave.minPrice,
        'avgPrice': cropToSave.avgPrice,
        'maxPrice': cropToSave.maxPrice,
        'changeAmount': cropToSave.changeAmount,
        'changePercentage': cropToSave.changePercentage,
        'isRise': cropToSave.isRise,
        'lastUpdated': cropToSave.lastUpdated,
        'priceUnit': cropToSave.priceUnit,
        'history': cropToSave.history.map((h) => {
          'date': h.date,
          'minPrice': h.minPrice,
          'avgPrice': h.avgPrice,
          'maxPrice': h.maxPrice,
        }).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('Crop ${cropToSave.name} successfully written to Firestore');
      return true;
    } catch (e) {
      debugPrint('Error adding crop to Firestore: $e');
      return false;
    }
  }

  Future<bool> updateCrop(CropRate updated) async {
    final idx = _crops.indexWhere((c) => c.id == updated.id);
    final now = DateTime.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final today = _selectedDate;

    final List<PriceHistoryRecord> newHistory = List.from(
      updated.history.isNotEmpty
          ? updated.history
          : CropRate.generateDefaultHistory(updated.minPrice, updated.avgPrice, updated.maxPrice),
    );
    final hIdx = newHistory.indexWhere((h) => h.date == today || h.date.startsWith(today.split(' ').first));
    if (hIdx != -1) {
      newHistory[hIdx] = PriceHistoryRecord(
        date: newHistory[hIdx].date,
        minPrice: updated.minPrice,
        avgPrice: updated.avgPrice,
        maxPrice: updated.maxPrice,
      );
    } else {
      newHistory.insert(
        0,
        PriceHistoryRecord(
          date: today,
          minPrice: updated.minPrice,
          avgPrice: updated.avgPrice,
          maxPrice: updated.maxPrice,
        ),
      );
      if (newHistory.length > 7) newHistory.removeLast();
    }

    final sanitized = updated.copyWith(
      gujaratiName: '',
      lastUpdated: '$_selectedDate, $timeStr',
      history: newHistory,
    );

    if (idx != -1) {
      _crops[idx] = sanitized;
    } else {
      _crops.add(sanitized);
    }
    _saveCropsToPreferences();
    notifyListeners();

    try {
      await FirebaseFirestore.instance.collection('crops').doc(sanitized.id).set({
        'id': sanitized.id,
        'yardId': sanitized.yardId,
        'name': sanitized.name,
        'gujaratiName': '',
        'imageAsset': sanitized.imageAsset,
        'arrivalBags': sanitized.arrivalBags,
        'totalQuantityKg': sanitized.totalQuantityKg,
        'minPrice': sanitized.minPrice,
        'avgPrice': sanitized.avgPrice,
        'maxPrice': sanitized.maxPrice,
        'changeAmount': sanitized.changeAmount,
        'changePercentage': sanitized.changePercentage,
        'isRise': sanitized.isRise,
        'lastUpdated': sanitized.lastUpdated,
        'priceUnit': sanitized.priceUnit,
        'history': newHistory.map((h) => {
          'date': h.date,
          'minPrice': h.minPrice,
          'avgPrice': h.avgPrice,
          'maxPrice': h.maxPrice,
        }).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('Crop ${sanitized.name} successfully updated and saved to Firestore');
      return true;
    } catch (e) {
      debugPrint('Error updating crop in Firestore: $e');
      return false;
    }
  }

  Future<bool> deleteCrop(String cropId) async {
    _crops.removeWhere((c) => c.id == cropId);
    _saveCropsToPreferences();
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('crops').doc(cropId).delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateCropPrice({
    required String cropId,
    String? yardId,
    int? arrival,
    int? minPrice,
    int? avgPrice,
    int? maxPrice,
  }) async {
    final targetYard = yardId ?? _selectedYardId;
    var idx = _crops.indexWhere((c) =>
        (c.id == cropId || c.id == '${targetYard}_$cropId' || c.name.toLowerCase() == cropId.toLowerCase()) &&
        c.yardId == targetYard);
    if (idx == -1) {
      idx = _crops.indexWhere((c) => c.id == cropId);
    }
    if (idx == -1) {
      idx = _crops.indexWhere((c) => c.name.toLowerCase() == cropId.toLowerCase() && c.yardId == targetYard);
    }

    CropRate current;
    if (idx != -1) {
      current = _crops[idx];
    } else {
      final template = _crops.firstWhere(
        (c) => c.name.toLowerCase() == cropId.toLowerCase() || c.id.toLowerCase().contains(cropId.toLowerCase()),
        orElse: () => _crops.first,
      );
      final newId = '${targetYard}_${cropId.toLowerCase().replaceAll(' ', '_')}';
      current = template.copyWith(
        id: newId,
        yardId: targetYard,
        name: template.name,
      );
      _crops.add(current);
      idx = _crops.length - 1;
    }

    final newMin = minPrice ?? current.minPrice;
    final newAvg = avgPrice ?? current.avgPrice;
    final newMax = maxPrice ?? current.maxPrice;
    final newArrival = arrival ?? current.arrivalBags;
    final newQuantity = newArrival * 20;

    final oldAvg = current.avgPrice;
    final diff = newAvg - oldAvg;
    final pct = oldAvg > 0 ? (diff.abs() / oldAvg) * 100 : 0.0;

    final now = DateTime.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final today = _selectedDate;

    final List<PriceHistoryRecord> newHistory = List.from(
      current.history.isNotEmpty
          ? current.history
          : CropRate.generateDefaultHistory(current.minPrice, current.avgPrice, current.maxPrice),
    );
    final hIdx = newHistory.indexWhere((h) => h.date == today || h.date.startsWith(today.split(' ').first));
    if (hIdx != -1) {
      newHistory[hIdx] = PriceHistoryRecord(
        date: newHistory[hIdx].date,
        minPrice: newMin,
        avgPrice: newAvg,
        maxPrice: newMax,
      );
    } else {
      newHistory.insert(
        0,
        PriceHistoryRecord(
          date: today,
          minPrice: newMin,
          avgPrice: newAvg,
          maxPrice: newMax,
        ),
      );
      if (newHistory.length > 7) newHistory.removeLast();
    }

    final updated = current.copyWith(
      arrivalBags: newArrival,
      totalQuantityKg: newQuantity,
      minPrice: newMin,
      avgPrice: newAvg,
      maxPrice: newMax,
      changeAmount: diff,
      changePercentage: double.parse(pct.toStringAsFixed(2)),
      isRise: diff >= 0,
      lastUpdated: '$_selectedDate, $timeStr',
      history: newHistory,
    );
    _crops[idx] = updated;
    _saveCropsToPreferences();
    notifyListeners();

    try {
      await FirebaseFirestore.instance.collection('crops').doc(updated.id).set({
        'id': updated.id,
        'yardId': updated.yardId,
        'name': updated.name,
        'gujaratiName': updated.gujaratiName,
        'imageAsset': updated.imageAsset,
        'arrivalBags': newArrival,
        'totalQuantityKg': newQuantity,
        'minPrice': newMin,
        'avgPrice': newAvg,
        'maxPrice': newMax,
        'changeAmount': diff,
        'changePercentage': double.parse(pct.toStringAsFixed(2)),
        'isRise': diff >= 0,
        'lastUpdated': updated.lastUpdated,
        'priceUnit': current.priceUnit,
        'history': newHistory.map((h) => {
          'date': h.date,
          'minPrice': h.minPrice,
          'avgPrice': h.avgPrice,
          'maxPrice': h.maxPrice,
        }).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('Crop price for ${updated.name} stored in Firestore successfully');
      return true;
    } catch (e) {
      debugPrint('Error storing crop price in Firestore: $e');
      return false;
    }
  }

  // ── Yard Operations ───────────────────────────────────────────────────────────
  Future<bool> addYard(YardModel yard) async {
    final idx = _yards.indexWhere((y) => y.id == yard.id);
    if (idx != -1) {
      _yards[idx] = yard;
    } else {
      _yards.add(yard);
    }
    _saveYardsToPreferences();
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('yards').doc(yard.id).set({
        'id': yard.id,
        'name': yard.name,
        'city': yard.city,
        'address': yard.address,
        'contactNumber': yard.contactNumber,
        'totalShops': yard.totalShops,
        'establishedYear': yard.establishedYear,
        'imageAsset': yard.imageAsset,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('Yard ${yard.name} saved to Firebase Firestore');
      return true;
    } catch (e) {
      debugPrint('Error saving yard to Firestore: $e');
      return false;
    }
  }

  Future<bool> updateYard(YardModel updated) async {
    final idx = _yards.indexWhere((y) => y.id == updated.id);
    if (idx != -1) {
      _yards[idx] = updated;
    } else {
      _yards.add(updated);
    }
    _saveYardsToPreferences();
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('yards').doc(updated.id).set({
        'id': updated.id,
        'name': updated.name,
        'city': updated.city,
        'address': updated.address,
        'contactNumber': updated.contactNumber,
        'totalShops': updated.totalShops,
        'establishedYear': updated.establishedYear,
        'imageAsset': updated.imageAsset,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('Yard ${updated.name} updated in Firebase Firestore');
      return true;
    } catch (e) {
      debugPrint('Error updating yard in Firestore: $e');
      return false;
    }
  }

  Future<bool> deleteYard(String yardId) async {
    _yards.removeWhere((y) => y.id == yardId);
    _saveYardsToPreferences();
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('yards').doc(yardId).delete();
      debugPrint('Yard $yardId deleted from Firebase Firestore');
      return true;
    } catch (e) {
      debugPrint('Error deleting yard from Firestore: $e');
      return false;
    }
  }

  // ── Shop Operations ───────────────────────────────────────────────────────────
  Future<bool> addShop(ShopModel shop) async {
    final idx = _shops.indexWhere((s) => s.id == shop.id);
    if (idx != -1) {
      _shops[idx] = shop;
    } else {
      _shops.add(shop);
    }
    _saveShopsToPreferences();
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('shops').doc(shop.id).set({
        'id': shop.id,
        'number': shop.number,
        'name': shop.name,
        'phoneNumber': shop.phoneNumber,
        'yardId': shop.yardId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('Shop ${shop.name} saved to Firebase Firestore');
      return true;
    } catch (e) {
      debugPrint('Error saving shop to Firestore: $e');
      return false;
    }
  }

  Future<bool> updateShop(ShopModel updated) async {
    final idx = _shops.indexWhere((s) => s.id == updated.id);
    if (idx != -1) {
      _shops[idx] = updated;
    } else {
      _shops.add(updated);
    }
    _saveShopsToPreferences();
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('shops').doc(updated.id).set({
        'id': updated.id,
        'number': updated.number,
        'name': updated.name,
        'phoneNumber': updated.phoneNumber,
        'yardId': updated.yardId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('Shop ${updated.name} updated in Firebase Firestore');
      return true;
    } catch (e) {
      debugPrint('Error updating shop in Firestore: $e');
      return false;
    }
  }

  Future<bool> deleteShop(String shopId) async {
    _shops.removeWhere((s) => s.id == shopId);
    _saveShopsToPreferences();
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('shops').doc(shopId).delete();
      debugPrint('Shop $shopId deleted from Firebase Firestore');
      return true;
    } catch (e) {
      debugPrint('Error deleting shop from Firestore: $e');
      return false;
    }
  }

  // ── Push Alerts ───────────────────────────────────────────────────────────────
  Future<void> sendPushAlert(String message) async {
    if (message.trim().isNotEmpty) {
      _alerts.insert(0, message.trim());
      notifyListeners();
      try {
        await FirebaseFirestore.instance.collection('alerts').add({
          'message': message.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        debugPrint('Alert "$message" sent to Firebase Firestore');
      } catch (e) {
        debugPrint('Error sending alert to Firestore: $e');
      }
    }
  }

  Future<bool> addUser(UserModel user) async {
    _users = deduplicateUserList([..._users, user]);
    _saveUsersToPreferences();
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.id).set({
        'uid': user.id,
        'id': user.id,
        'name': user.name,
        'displayName': user.name,
        'email': user.email.trim().toLowerCase(),
        'phone': user.phoneNumber,
        'phoneNumber': user.phoneNumber,
        'role': user.role,
        'isActive': user.isActive,
        'isBlocked': user.isBlocked,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('User ${user.name} saved to Firebase Firestore');
      return true;
    } catch (e) {
      debugPrint('Error saving user to Firestore: $e');
      return false;
    }
  }

  Future<bool> toggleUserBlock(String userId) async {
    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx != -1) {
      _users[idx].isBlocked = !_users[idx].isBlocked;
      _users[idx].isActive = !_users[idx].isBlocked;
      _saveUsersToPreferences();
      notifyListeners();
      try {
        await FirebaseFirestore.instance.collection('users').doc(userId).set({
          'isBlocked': _users[idx].isBlocked,
          'isActive': _users[idx].isActive,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        debugPrint('User $userId block state updated in Firestore');
        return true;
      } catch (e) {
        debugPrint('Error updating user block state in Firestore: $e');
        return false;
      }
    }
    return false;
  }

  Future<bool> deleteUser(String userId) async {
    _users.removeWhere((u) => u.id == userId);
    _saveUsersToPreferences();
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).delete();
      debugPrint('User $userId deleted from Firebase Firestore');
      return true;
    } catch (e) {
      debugPrint('Error deleting user from Firestore: $e');
      return false;
    }
  }

  Future<void> makePhoneCall(String phoneNumber) async {
    final cleaned = phoneNumber.replaceAll(' ', '');
    final uri = Uri.parse('tel:$cleaned');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  Future<void> sendEmail(String email) async {
    final uri = Uri.parse('mailto:$email');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }
}

