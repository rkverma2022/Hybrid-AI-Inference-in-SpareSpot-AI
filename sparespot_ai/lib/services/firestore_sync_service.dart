import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/rack_location.dart';
import '../models/spare_part.dart';

/// Syncs inventory parts and racks with Cloud Firestore while keeping the
/// local SQLite / SharedPreferences database as an offline-first mirror.
class FirestoreSyncService {
  static final FirestoreSyncService _instance =
      FirestoreSyncService._internal();
  factory FirestoreSyncService() => _instance;
  FirestoreSyncService._internal();

  static const String _partsCollection = 'parts';
  static const String _racksCollection = 'racks';

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _partsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _racksSub;

  bool _isCloudSynced = false;
  DateTime? _lastSyncAt;
  String? _lastError;

  bool get isAvailable => Firebase.apps.isNotEmpty;
  bool get isCloudSynced => _isCloudSynced;
  DateTime? get lastSyncAt => _lastSyncAt;
  String? get lastError => _lastError;

  FirebaseFirestore? get _firestore =>
      isAvailable ? FirebaseFirestore.instance : null;

  /// Starts real-time Firestore listeners for `parts` and `racks`.
  ///
  /// - If Firestore collections are empty on first run, seeds them from
  ///   [localParts] and [localRacks].
  /// - Whenever Firestore pushes updates (from cloud or console edits),
  ///   [onPartsFromCloud] / [onRacksFromCloud] are invoked to update the local
  ///   SQLite + SharedPreferences cache automatically.
  /// - When offline, Firestore's local cache / error handling keeps the app
  ///   running on the local database without blocking.
  Future<void> startRealtimeSync({
    required List<SparePart> localParts,
    required List<RackLocation> localRacks,
    required Future<void> Function(List<SparePart> parts) onPartsFromCloud,
    required Future<void> Function(List<RackLocation> racks) onRacksFromCloud,
  }) async {
    final db = _firestore;
    if (db == null) return;

    try {
      db.settings = const Settings(persistenceEnabled: true);
    } catch (_) {
      // Settings may already be locked if Firestore was accessed earlier.
    }

    // Seed cloud database if empty (best-effort, non-blocking on offline).
    unawaited(_seedIfEmpty(db, localParts, localRacks));

    await _partsSub?.cancel();
    _partsSub = db.collection(_partsCollection).snapshots().listen(
      (snapshot) async {
        if (snapshot.docs.isEmpty) return;
        try {
          final cloudParts = snapshot.docs
              .map((doc) => SparePart.fromJson({...doc.data(), 'id': doc.id}))
              .toList();
          _isCloudSynced = !snapshot.metadata.isFromCache;
          _lastSyncAt = DateTime.now();
          _lastError = null;
          await onPartsFromCloud(cloudParts);
        } catch (e) {
          _lastError = e.toString();
          debugPrint('[FirestoreSync] Error parsing parts snapshot: $e');
        }
      },
      onError: (Object e) {
        _isCloudSynced = false;
        _lastError = e.toString();
        debugPrint('[FirestoreSync] Parts listener error (using local DB): $e');
      },
    );

    await _racksSub?.cancel();
    _racksSub = db.collection(_racksCollection).snapshots().listen(
      (snapshot) async {
        if (snapshot.docs.isEmpty) return;
        try {
          final cloudRacks = snapshot.docs
              .map(
                (doc) => RackLocation.fromJson({
                  ...doc.data(),
                  'rackId': doc.id,
                }),
              )
              .toList();
          _isCloudSynced = !snapshot.metadata.isFromCache;
          _lastSyncAt = DateTime.now();
          _lastError = null;
          await onRacksFromCloud(cloudRacks);
        } catch (e) {
          _lastError = e.toString();
          debugPrint('[FirestoreSync] Error parsing racks snapshot: $e');
        }
      },
      onError: (Object e) {
        _isCloudSynced = false;
        _lastError = e.toString();
        debugPrint('[FirestoreSync] Racks listener error (using local DB): $e');
      },
    );
  }

  Future<void> _seedIfEmpty(
    FirebaseFirestore db,
    List<SparePart> localParts,
    List<RackLocation> localRacks,
  ) async {
    try {
      final partsSnap = await db
          .collection(_partsCollection)
          .limit(1)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 6));
      if (partsSnap.docs.isEmpty && localParts.isNotEmpty) {
        await replaceAllParts(localParts);
      }

      final racksSnap = await db
          .collection(_racksCollection)
          .limit(1)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 6));
      if (racksSnap.docs.isEmpty && localRacks.isNotEmpty) {
        await replaceAllRacks(localRacks);
      }
    } catch (e) {
      // Offline or Firestore not enabled yet — local DB remains active.
      debugPrint('[FirestoreSync] Initial cloud seed skipped/offline: $e');
    }
  }

  Future<void> upsertPart(SparePart part) async {
    final db = _firestore;
    if (db == null) return;
    try {
      await db.collection(_partsCollection).doc(part.id).set({
        ...part.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      _lastSyncAt = DateTime.now();
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[FirestoreSync] upsertPart error (saved locally): $e');
    }
  }

  Future<void> deletePart(String partId) async {
    final db = _firestore;
    if (db == null) return;
    try {
      await db.collection(_partsCollection).doc(partId).delete();
      _lastSyncAt = DateTime.now();
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[FirestoreSync] deletePart error (deleted locally): $e');
    }
  }

  Future<void> upsertPartsBulk(List<SparePart> parts) async {
    final db = _firestore;
    if (db == null || parts.isEmpty) return;
    try {
      final batch = db.batch();
      for (final part in parts) {
        final ref = db.collection(_partsCollection).doc(part.id);
        batch.set(ref, {
          ...part.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
      _lastSyncAt = DateTime.now();
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[FirestoreSync] upsertPartsBulk error (saved locally): $e');
    }
  }

  Future<void> replaceAllParts(List<SparePart> parts) async {
    final db = _firestore;
    if (db == null) return;
    try {
      final existing = await db.collection(_partsCollection).get();
      final incomingIds = parts.map((p) => p.id).toSet();
      final batch = db.batch();
      for (final doc in existing.docs) {
        if (!incomingIds.contains(doc.id)) {
          batch.delete(doc.reference);
        }
      }
      for (final part in parts) {
        batch.set(db.collection(_partsCollection).doc(part.id), {
          ...part.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      _lastSyncAt = DateTime.now();
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[FirestoreSync] replaceAllParts error (saved locally): $e');
    }
  }

  Future<void> upsertRack(RackLocation rack) async {
    final db = _firestore;
    if (db == null) return;
    try {
      await db.collection(_racksCollection).doc(rack.rackId).set({
        ...rack.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      _lastSyncAt = DateTime.now();
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[FirestoreSync] upsertRack error (saved locally): $e');
    }
  }

  Future<void> deleteRack(String rackId) async {
    final db = _firestore;
    if (db == null) return;
    try {
      await db.collection(_racksCollection).doc(rackId).delete();
      _lastSyncAt = DateTime.now();
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[FirestoreSync] deleteRack error (deleted locally): $e');
    }
  }

  Future<void> replaceAllRacks(List<RackLocation> racks) async {
    final db = _firestore;
    if (db == null) return;
    try {
      final batch = db.batch();
      for (final rack in racks) {
        batch.set(db.collection(_racksCollection).doc(rack.rackId), {
          ...rack.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      _lastSyncAt = DateTime.now();
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[FirestoreSync] replaceAllRacks error (saved locally): $e');
    }
  }

  Future<void> dispose() async {
    await _partsSub?.cancel();
    await _racksSub?.cancel();
  }
}
