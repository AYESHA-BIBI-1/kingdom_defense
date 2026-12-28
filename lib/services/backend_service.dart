import 'package:supabase_flutter/supabase_flutter.dart';

class BackendService {
  static SupabaseClient get _db => Supabase.instance.client;

  static User? get user => _db.auth.currentUser;

  // Returns true when signed in straight away, false when a code was emailed
  static Future<bool> signUp(
    String email,
    String password,
    String username,
  ) async {
    final res = await _db.auth.signUp(
      email: email,
      password: password,
      data: {'username': username},
    );
    // Supabase returns a user with no identities if the email is already used
    if (res.user?.identities?.isEmpty ?? false) {
      throw const AuthException(
          'This email is already registered. Please log in.');
    }
    return res.session != null;
  }

  static Future<void> verifyCode(String email, String code) async {
    await _db.auth.verifyOTP(email: email, token: code, type: OtpType.signup);
  }

  static Future<void> resendCode(String email) async {
    await _db.auth.resend(type: OtpType.signup, email: email);
  }

  static Future<void> signIn(String email, String password) async {
    await _db.auth.signInWithPassword(email: email, password: password);
  }

  static Future<void> signOut() async {
    await _db.auth.signOut();
  }

  static Future<String> username() async {
    final uid = user?.id;
    if (uid == null) return '';
    final row = await _db
        .from('profiles')
        .select('username')
        .eq('id', uid)
        .maybeSingle();
    return (row?['username'] as String?) ?? '';
  }

  // The current player's best score on every map
  static Future<Map<String, int>> loadBestScores() async {
    final uid = user?.id;
    if (uid == null) return {};
    final rows = await _db
        .from('level_progress')
        .select('map_name, best_score')
        .eq('user_id', uid);
    return {
      for (final r in rows) r['map_name'] as String: r['best_score'] as int,
    };
  }

  // Saves progress, and updates the leaderboard only for a new personal best
  static Future<void> submitResult({
    required String mapName,
    required int score,
    required int wave,
    required bool victory,
    required int stars,
  }) async {
    final uid = user?.id;
    if (uid == null) return;

    final old = await _db
        .from('level_progress')
        .select()
        .eq('user_id', uid)
        .eq('map_name', mapName)
        .maybeSingle();

    final oldScore = (old?['best_score'] as int?) ?? 0;
    final oldWave = (old?['best_wave'] as int?) ?? 0;
    final oldStars = (old?['stars'] as int?) ?? 0;
    final oldDone = (old?['completed'] as bool?) ?? false;

    await _db.from('level_progress').upsert({
      'user_id': uid,
      'map_name': mapName,
      'best_score': score > oldScore ? score : oldScore,
      'best_wave': wave > oldWave ? wave : oldWave,
      'stars': stars > oldStars ? stars : oldStars,
      'completed': oldDone || victory,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,map_name');

    if (score > oldScore) {
      await _db.from('leaderboard_scores').upsert({
        'user_id': uid,
        'map_name': mapName,
        'score': score,
      }, onConflict: 'user_id,map_name');
    }
  }

  // The 20 best players on a map
  static Future<List<Map<String, dynamic>>> topScores(String mapName) async {
    final rows = await _db
        .from('leaderboard_scores')
        .select('score, user_id, profiles(username)')
        .eq('map_name', mapName)
        .order('score', ascending: false)
        .limit(20);
    return List<Map<String, dynamic>>.from(rows);
  }
}