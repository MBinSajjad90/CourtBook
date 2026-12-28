import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/venue.dart';

class CourtBookApi {
  CourtBookApi._();
  static final CourtBookApi instance = CourtBookApi._();

  /// On Web: localhost:4000. On Physical Android Phone (same Wi-Fi): PC LAN IP 192.168.100.3:4000.
  /// Can also be updated live from Profile -> Backend Server URL (e.g. Render HTTPS URL).
  String baseUrl = kIsWeb
      ? 'http://localhost:4000/api/v1'
      : 'http://192.168.100.3:4000/api/v1';

  String? token;
  String? userId;
  String? sessionId;
  String userRole = 'player';
  String userCity = 'Lahore';
  String userName = 'Guest Player';
  String userPhone = '';
  bool payoutOtpVerified = false;
  bool ownerOnboardingCompleted = false;

  // Real Mobile GPS coordinates captured on SplashScreen / Gate GPS
  double userLat = 31.5546;
  double userLng = 74.2945;
  bool hasRealGps = false;

  bool isBackendOnline = false;
  String? lastError;

  final Set<String> savedVenueIds = {};

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  void toggleSaved(String venueId) {
    if (savedVenueIds.contains(venueId)) {
      savedVenueIds.remove(venueId);
    } else {
      savedVenueIds.add(venueId);
    }
  }

  bool isSaved(String venueId) => savedVenueIds.contains(venueId);

  Future<({bool ok, bool smsSent, String? devHint, String? error})> requestOtp(String phone) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/request-otp'),
            headers: _headers,
            body: jsonEncode({'phone': phone}),
          )
          .timeout(const Duration(seconds: 6));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        isBackendOnline = true;
        lastError = null;
        return (
          ok: true,
          smsSent: data['smsSent'] == true,
          devHint: data['devOtpHint']?.toString(),
          error: null,
        );
      }
      return (
        ok: false,
        smsSent: false,
        devHint: null,
        error: data['error']?.toString() ?? 'OTP request failed (${res.statusCode})',
      );
    } catch (e) {
      isBackendOnline = false;
      lastError = 'Cannot reach server ($baseUrl). Check Wi-Fi or Server URL.';
      return (ok: false, smsSent: false, devHint: null, error: lastError);
    }
  }

  Future<({bool ok, String? error})> verifyOtp({
    required String phone,
    required String code,
    required String role,
    required String city,
    String deviceLabel = 'Mobile Device',
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/verify-otp'),
            headers: _headers,
            body: jsonEncode({
              'phone': phone,
              'code': code,
              'role': role,
              'city': city,
              'deviceLabel': deviceLabel,
            }),
          )
          .timeout(const Duration(seconds: 6));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        isBackendOnline = true;
        lastError = null;
        token = data['token']?.toString();
        final user = data['user'] as Map<String, dynamic>?;
        final session = data['session'] as Map<String, dynamic>?;
        userId = user?['id']?.toString();
        userPhone = user?['phone']?.toString() ?? phone;
        userRole = user?['role']?.toString() ?? role;
        userCity = user?['city']?.toString() ?? city;
        userName = user?['fullName']?.toString() ?? (role == 'owner' ? 'Court Owner' : 'Player');
        payoutOtpVerified = user?['payoutOtpVerified'] == true;
        ownerOnboardingCompleted = payoutOtpVerified;
        sessionId = session?['id']?.toString();
        return (ok: true, error: null);
      }
      return (ok: false, error: data['error']?.toString() ?? 'Invalid OTP');
    } catch (_) {
      isBackendOnline = false;
      lastError = 'Cannot reach server ($baseUrl). Connect to same Wi-Fi or update Server URL.';
      return (ok: false, error: lastError);
    }
  }

  Future<({bool ok, String? error})> upgradeToOwner({
    required String fullName,
    required String city,
  }) async {
    if (token == null) {
      return (ok: false, error: 'Please log in with your +92 mobile number first.');
    }
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/upgrade-owner'),
            headers: _headers,
            body: jsonEncode({'fullName': fullName, 'city': city}),
          )
          .timeout(const Duration(seconds: 6));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        isBackendOnline = true;
        token = data['token']?.toString() ?? token;
        userRole = 'owner';
        userName = fullName;
        userCity = city;
        return (ok: true, error: null);
      }
      return (ok: false, error: data['error']?.toString() ?? 'Could not switch to Owner Mode');
    } catch (_) {
      isBackendOnline = false;
      return (ok: false, error: 'Cannot reach server ($baseUrl).');
    }
  }

  /// Fetches ONLY real approved venues from Supabase PostGIS (NO dummy fallback!)
  Future<List<Venue>> fetchNearbyVenues({
    double? lat,
    double? lng,
    double radiusKm = 3.0,
    String sport = 'All',
    bool freeTodayOnly = false,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/venues/nearby').replace(queryParameters: {
        'lat': (lat ?? userLat).toString(),
        'lng': (lng ?? userLng).toString(),
        'radius_km': radiusKm.toString(),
        if (sport != 'All') 'sport': _toApiSport(sport),
        if (freeTodayOnly) 'free_today': 'true',
      });
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        isBackendOnline = true;
        lastError = null;
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final raw = (body['venues'] as List<dynamic>? ?? []);
        return raw.map((e) => _venueFromApi(e as Map<String, dynamic>)).toList();
      }
      lastError = 'Server returned HTTP ${res.statusCode}';
    } catch (_) {
      isBackendOnline = false;
      lastError = 'Offline: Cannot reach $baseUrl';
    }
    return [];
  }

  /// Fetches ONLY the logged-in owner's real venues from Supabase (pending, approved, suspended)
  Future<List<Map<String, dynamic>>> fetchOwnerVenues() async {
    if (token == null) return [];
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/owner/venues'), headers: _headers)
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        isBackendOnline = true;
        lastError = null;
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        return (body['venues'] as List<dynamic>? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    } catch (_) {
      isBackendOnline = false;
    }
    return [];
  }

  Future<void> logLead(String venueId, String eventType) async {
    try {
      await http
          .post(
            Uri.parse('$baseUrl/venues/$venueId/lead'),
            headers: _headers,
            body: jsonEncode({
              'eventType': eventType,
              if (userId != null) 'userId': userId,
            }),
          )
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<bool> submitPayFee({
    required String venueId,
    required int amountPkr,
    required String method,
    required String txnRef,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/fees'),
            headers: _headers,
            body: jsonEncode({
              'venueId': venueId,
              'amountPkr': amountPkr,
              'method': method.toLowerCase(),
              'txnRef': txnRef,
            }),
          )
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  Future<void> sendChatMessage({required String venueId, required String body}) async {
    try {
      await http
          .post(
            Uri.parse('$baseUrl/chats/send'),
            headers: _headers,
            body: jsonEncode({'venueId': venueId, 'body': body}),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<({bool ok, String? devHint, String? error})> requestPayoutOtp({
    required String payoutType,
    required String payoutAccountNo,
    required String payoutTitle,
  }) async {
    if (token == null) {
      return (ok: false, devHint: null, error: 'Please log in with your +92 number first.');
    }
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/payout/request-otp'),
            headers: _headers,
            body: jsonEncode({
              'payoutType': payoutType.toLowerCase(),
              'payoutAccountNo': payoutAccountNo,
              'payoutTitle': payoutTitle,
            }),
          )
          .timeout(const Duration(seconds: 6));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        return (ok: true, devHint: data['devOtpHint']?.toString() ?? '654321', error: null);
      }
      return (ok: false, devHint: null, error: data['error']?.toString() ?? 'Failed to request payout OTP');
    } catch (_) {
      return (ok: false, devHint: null, error: 'Cannot reach server ($baseUrl).');
    }
  }

  Future<({bool ok, String? error})> verifyPayoutOtp(String code) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/payout/verify-otp'),
            headers: _headers,
            body: jsonEncode({'code': code}),
          )
          .timeout(const Duration(seconds: 6));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        payoutOtpVerified = true;
        ownerOnboardingCompleted = true;
        return (ok: true, error: null);
      }
      return (ok: false, error: data['error']?.toString() ?? 'Invalid Payout OTP');
    } catch (_) {
      return (ok: false, error: 'Cannot reach server ($baseUrl).');
    }
  }

  Future<({bool ok, String message})> registerVenue(Map<String, dynamic> payload) async {
    if (token == null) {
      return (ok: false, message: 'Please log in with your mobile number before uploading a court.');
    }
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/owner/venues'),
            headers: _headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 8));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 201) {
        return (
          ok: true,
          message: data['message']?.toString() ?? 'Court submitted for Web Admin approval!',
        );
      }
      return (
        ok: false,
        message: data['error']?.toString() ?? 'Submission failed (HTTP ${res.statusCode})',
      );
    } catch (_) {
      return (ok: false, message: 'Cannot reach backend server ($baseUrl). Check Wi-Fi / Server URL.');
    }
  }

  Future<void> toggleOwnerSlot({required String slotId, required String status}) async {
    try {
      await http
          .patch(
            Uri.parse('$baseUrl/owner/slots/toggle'),
            headers: _headers,
            body: jsonEncode({'slotId': slotId, 'status': status}),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> fetchActiveSessions() async {
    if (token == null) return [];
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/auth/sessions'), headers: _headers)
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return (data['sessions'] as List<dynamic>? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> revokeSession(String id) async {
    try {
      await http
          .delete(Uri.parse('$baseUrl/auth/sessions/$id'), headers: _headers)
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<bool> submitBannerRent({
    required String venueId,
    required String planType,
    required int amountPkr,
    required String paymentMethod,
    required String paymentProof,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/owner/banners'),
            headers: _headers,
            body: jsonEncode({
              'venueId': venueId,
              'planType': planType,
              'amountPkr': amountPkr,
              'bannerImgUrl': 'https://cdn.courtbook.pk/banners/default.webp',
              'paymentMethod': paymentMethod.toLowerCase(),
              'paymentProof': paymentProof,
            }),
          )
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  String _toApiSport(String uiSport) {
    switch (uiSport.toLowerCase()) {
      case 'cricket':
        return 'indoor_cricket';
      case 'badminton':
        return 'badminton';
      case 'basketball':
        return 'basketball';
      default:
        return 'all';
    }
  }

  Venue venueFromJson(Map<String, dynamic> j) => _venueFromApi(j);

  Venue _venueFromApi(Map<String, dynamic> j) {
    final specs = <String, String>{};
    if (j['sportSpecs'] is Map) {
      (j['sportSpecs'] as Map).forEach((k, v) => specs[k.toString()] = v.toString());
    }
    final hourly = (j['baseHourlyPkr'] as num?)?.toInt() ?? 2500;
    return Venue(
      id: j['id'].toString(),
      name: j['name']?.toString() ?? 'Court',
      sport: _prettySport(j['sportType']?.toString() ?? 'indoor_cricket'),
      area: j['areaName']?.toString() ?? '',
      city: j['city']?.toString() ?? 'Lahore',
      address: j['addressText']?.toString() ?? '',
      distanceKm: (j['distanceKm'] as num?)?.toDouble() ?? 0.0,
      lat: (j['lat'] as num?)?.toDouble() ?? userLat,
      lng: (j['lng'] as num?)?.toDouble() ?? userLng,
      hourlyPkr: hourly,
      noOfCourts: (j['noOfCourts'] as num?)?.toInt() ?? 1,
      pitchType: j['surfaceType']?.toString() ?? 'Mat',
      ownerName: j['ownerName']?.toString() ?? 'Owner',
      contactPhone: j['contactPhone']?.toString() ?? '',
      whatsappPhone: j['whatsappPhone']?.toString() ?? '',
      managerName: j['managerName']?.toString(),
      managerPhone: j['managerPhone']?.toString(),
      payoutMethod: 'JazzCash',
      payoutAccount: 'Verified',
      payoutTitle: j['ownerName']?.toString() ?? 'Owner',
      lengthFt: (j['courtLengthFt'] as num?)?.toDouble(),
      widthFt: (j['courtWidthFt'] as num?)?.toDouble(),
      heightFt: (j['courtHeightFt'] as num?)?.toDouble(),
      hasFloodlights: j['hasFloodlights'] == true,
      hasUps: j['hasUps'] == true,
      loadsheddingHours: j['loadsheddingHours']?.toString(),
      hasGenerator: j['hasGenerator'] == true,
      generatorHourlyPkr: (j['generatorHourlyPkr'] as num?)?.toInt(),
      hasCamera: j['hasCamera'] == true,
      gearSpecs: specs,
      isFeatured: j['isFeatured'] == true,
      slots: [
        TimeSlot(label: '5 PM', status: SlotStatus.free, pricePkr: hourly),
        TimeSlot(label: '6 PM', status: SlotStatus.free, pricePkr: hourly),
        TimeSlot(label: '7 PM', status: SlotStatus.free, pricePkr: hourly),
        TimeSlot(label: '8 PM', status: SlotStatus.free, pricePkr: hourly),
        TimeSlot(label: '9 PM', status: SlotStatus.free, pricePkr: hourly),
        TimeSlot(label: '10 PM', status: SlotStatus.free, pricePkr: hourly),
      ],
    );
  }

  String _prettySport(String raw) {
    switch (raw) {
      case 'indoor_cricket':
        return 'Indoor Cricket';
      case 'badminton':
        return 'Badminton';
      case 'basketball':
        return 'Basketball';
      default:
        return raw;
    }
  }
}
