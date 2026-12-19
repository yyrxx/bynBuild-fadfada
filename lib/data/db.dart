import 'package:supabase_flutter/supabase_flutter.dart';

/// Single access point for the Supabase client.
SupabaseClient get sb => Supabase.instance.client;

String? get currentUserId => sb.auth.currentUser?.id;

// ---------------------------------------------------------------------------
// safe casting helpers — PostgREST returns dynamic maps
// ---------------------------------------------------------------------------
int asInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}') ?? 0;
}

bool asBool(dynamic v) => v == true || v == 'true';

String asString(dynamic v) => v == null ? '' : '$v';

String? asStringOrNull(dynamic v) {
  if (v == null) return null;
  final s = '$v';
  return s.isEmpty ? null : s;
}

DateTime asDate(dynamic v) =>
    DateTime.tryParse('${v ?? ''}')?.toLocal() ?? DateTime.now();

Map<String, dynamic> asMap(dynamic v) =>
    v is Map<String, dynamic> ? v : Map<String, dynamic>.from(v as Map);

List<Map<String, dynamic>> asRows(dynamic v) {
  if (v is List) {
    return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
  return const [];
}
