import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hr360/models/ai_result.dart';

class AIRecruitmentService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final List<AIResult> _results = [];

  List<AIResult> get results => List.unmodifiable(_results);

  AIRecruitmentService() {
    _listenToResults();
  }

  void _listenToResults() {
    _firestore.collection('ai_recruitment_results').snapshots().listen((snapshot) {
      _results.clear();
      for (var doc in snapshot.docs) {
        try {
          _results.add(AIResult.fromJson(doc.data()));
        } catch (e) {
          // ignore malformed docs
        }
      }
      notifyListeners();
    }, onError: (error) {
      // handle errors silently or log
    });
  }
}
