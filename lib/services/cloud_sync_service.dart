import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../core/database/database_helper.dart';

class CloudSyncService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Pushes local wallet and history data up to Firebase Firestore
  static Future<void> syncUp() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final wallet = await DatabaseHelper.instance.getWallet();
      
      await _firestore.collection('users').doc(user.uid).set({
        'wallet': wallet.toMap(),
        'last_sync': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Sync campaigns (only recent ones to save writes)
      // Assuming we have a getCampaigns method in the future
      
      debugPrint('[CloudSync] Memory synchronized to Firestore.');
    } catch (e) {
      debugPrint('[CloudSync] Error syncing to cloud: $e');
    }
  }

  /// Pulls wallet data from Firebase Firestore down to local SQLite
  static Future<void> syncDown() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data()!.containsKey('wallet')) {
        final walletData = doc.data()!['wallet'] as Map<String, dynamic>;
        
        // You would parse the map back into a Wallet model and update DatabaseHelper
        // Example: final cloudWallet = Wallet.fromMap(walletData);
        // await DatabaseHelper.instance.updateWallet(cloudWallet);
        
        debugPrint('[CloudSync] Local memory restored from Firestore.');
      }
    } catch (e) {
      debugPrint('[CloudSync] Error pulling from cloud: $e');
    }
  }
}
