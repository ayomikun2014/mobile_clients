import 'package:supabase_flutter/supabase_flutter.dart';

/// Database wrapper around [SupabaseClient] PostgREST operations.
///
/// Replaces Cloud Firestore queries across repositories with type-safe
/// PostgreSQL queries and real-time Supabase subscriptions.
class SupabaseService {
  SupabaseService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  SupabaseClient get client => _client;

  /// Fetch a single row by ID from [tableName].
  Future<Map<String, dynamic>?> getDoc(String tableName, String docId) async {
    final res = await _client
        .from(tableName)
        .select()
        .eq('id', docId)
        .maybeSingle();
    return res;
  }

  /// Create or overwrite a row by ID in [tableName].
  Future<void> setDoc(
    String tableName,
    String docId,
    Map<String, dynamic> data,
  ) async {
    final payload = Map<String, dynamic>.from(data);
    payload['id'] = docId;
    await _client.from(tableName).upsert(payload);
  }

  /// Insert a new row, never updating an existing one.
  ///
  /// Use this wherever the row belongs to somebody else. [setDoc] upserts, and
  /// an upsert is INSERT ... ON CONFLICT DO UPDATE, so RLS also evaluates the
  /// table's UPDATE policy — which for rows like notifications is restricted to
  /// the owner. That silently rejected every notification addressed to the
  /// other party.
  Future<void> insertDoc(
    String tableName,
    String docId,
    Map<String, dynamic> data,
  ) async {
    final payload = Map<String, dynamic>.from(data);
    payload['id'] = docId;
    await _client.from(tableName).insert(payload);
  }

  /// Update fields of an existing row by ID in [tableName].
  Future<void> updateDoc(
    String tableName,
    String docId,
    Map<String, dynamic> data,
  ) async {
    await _client.from(tableName).update(data).eq('id', docId);
  }

  /// Delete a row by ID from [tableName].
  Future<void> deleteDoc(String tableName, String docId) async {
    await _client.from(tableName).delete().eq('id', docId);
  }

  /// Query list of rows from [tableName] with optional filters, sorting, and pagination.
  Future<List<Map<String, dynamic>>> queryCollection(
    String tableName, {
    List<QueryFilter>? filters,
    String? orderByField,
    bool descending = false,
    int? limit,
  }) async {
    dynamic query = _client.from(tableName).select();

    if (filters != null) {
      for (final filter in filters) {
        query = _applyFilter(query, filter);
      }
    }

    if (orderByField != null) {
      query = query.order(orderByField, ascending: !descending);
    }

    if (limit != null) {
      query = query.limit(limit);
    }

    final res = await query;
    return List<Map<String, dynamic>>.from(res as List);
  }

  /// Real-time stream of rows from [tableName].
  Stream<List<Map<String, dynamic>>> collectionStream(
    String tableName, {
    String primaryKey = 'id',
    String? orderByField,
    bool descending = false,
  }) {
    final stream = _client.from(tableName).stream(primaryKey: [primaryKey]);
    if (orderByField != null) {
      return stream.order(orderByField, ascending: !descending);
    }
    return stream;
  }

  /// Real-time stream of a single document by ID from [tableName].
  Stream<Map<String, dynamic>?> docStream(String tableName, String docId) {
    return _client
        .from(tableName)
        .stream(primaryKey: ['id'])
        .eq('id', docId)
        .map((list) => list.isNotEmpty ? list.first : null);
  }

  /// Create a batch helper for multi-table write operations.
  SupabaseBatch batch() => SupabaseBatch(_client);

  dynamic _applyFilter(dynamic query, QueryFilter filter) {
    if (filter.isEqualTo != null) {
      return query.eq(filter.field, filter.isEqualTo!);
    }
    if (filter.isNotEqualTo != null) {
      return query.neq(filter.field, filter.isNotEqualTo!);
    }
    if (filter.isLessThan != null) {
      return query.lt(filter.field, filter.isLessThan!);
    }
    if (filter.isLessThanOrEqualTo != null) {
      return query.lte(filter.field, filter.isLessThanOrEqualTo!);
    }
    if (filter.isGreaterThan != null) {
      return query.gt(filter.field, filter.isGreaterThan!);
    }
    if (filter.isGreaterThanOrEqualTo != null) {
      return query.gte(filter.field, filter.isGreaterThanOrEqualTo!);
    }
    if (filter.arrayContains != null) {
      return query.contains(filter.field, [filter.arrayContains]);
    }
    if (filter.whereIn != null && filter.whereIn!.isNotEmpty) {
      return query.inFilter(filter.field, filter.whereIn!);
    }
    return query;
  }
}

/// Query filter descriptor for Supabase queries.
class QueryFilter {
  const QueryFilter({
    required this.field,
    this.isEqualTo,
    this.isNotEqualTo,
    this.isLessThan,
    this.isLessThanOrEqualTo,
    this.isGreaterThan,
    this.isGreaterThanOrEqualTo,
    this.arrayContains,
    this.whereIn,
  });

  final String field;
  final Object? isEqualTo;
  final Object? isNotEqualTo;
  final Object? isLessThan;
  final Object? isLessThanOrEqualTo;
  final Object? isGreaterThan;
  final Object? isGreaterThanOrEqualTo;
  final Object? arrayContains;
  final List<Object>? whereIn;
}

/// Batch helper executing multiple upsert/delete operations.
class SupabaseBatch {
  SupabaseBatch(this._client);

  final SupabaseClient _client;
  final List<Future<dynamic> Function()> _operations = [];

  void set(String table, String id, Map<String, dynamic> data) {
    _operations.add(() {
      final payload = Map<String, dynamic>.from(data);
      payload['id'] = id;
      return _client.from(table).upsert(payload);
    });
  }

  void update(String table, String id, Map<String, dynamic> data) {
    _operations.add(() => _client.from(table).update(data).eq('id', id));
  }

  void delete(String table, String id) {
    _operations.add(() => _client.from(table).delete().eq('id', id));
  }

  Future<void> commit() async {
    for (final op in _operations) {
      await op();
    }
  }
}
