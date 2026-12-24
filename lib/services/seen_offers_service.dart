// ============================================================
// SeenOffersService — tracks which offer ids were already seen
// for each request, persisted in SharedPreferences.
// ============================================================
import 'package:shared_preferences/shared_preferences.dart';

class SeenOffersService {
  SeenOffersService._();
  static final SeenOffersService instance = SeenOffersService._();

  static const _keyPrefix = 'np_seen_offers_';

  String _key(String requestId) => '$_keyPrefix$requestId';

  /// Returns the seen offer ids for every given request id.
  Future<Map<String, Set<String>>> seenForRequests(
    Iterable<String> requestIds,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final id in requestIds)
        id: (prefs.getStringList(_key(id)) ?? const <String>[]).toSet(),
    };
  }

  /// Marks the given offer ids as seen for a request.
  Future<void> markOffersSeen(
    String requestId,
    Iterable<String> offerIds,
  ) async {
    final ids = offerIds.where((id) => id.isNotEmpty).toSet();
    if (ids.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = _key(requestId);
    final seen = (prefs.getStringList(key) ?? const <String>[]).toSet();
    seen.addAll(ids);
    await prefs.setStringList(key, seen.toList());
  }
}
