import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class DocumentService extends ChangeNotifier {
  static DocumentService? _instance;
  static DocumentService get instance => _instance ??= DocumentService._();
  DocumentService._();

  final List<Document> _documents = [];
  List<Document> get documents => _documents;

  Future<void> uploadDocument({
    required String name,
    required String type,
    required String category,
    required File file,
    bool isConfidential = false,
  }) async {
    try {
      // Get local directory
      final directory = await getApplicationDocumentsDirectory();
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_$name';
      final localFile = File('${directory.path}/$fileName');

      // Copy file to local storage
      await file.copy(localFile.path);

      final document = Document(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        type: type,
        url: localFile.path,
        size: await file.length(),
        uploadDate: DateTime.now(),
        category: category,
        isConfidential: isConfidential,
      );

      _documents.add(document);
      notifyListeners();
    } catch (e) {
      throw Exception('Failed to upload document: $e');
    }
  }

  Future<void> downloadDocument(Document document) async {
    // Simplified download logic without permission handling
    final downloadsDir = Directory('/storage/emulated/0/Download');
    if (!await downloadsDir.exists()) {
      await downloadsDir.create();
    }

    final sourceFile = File(document.url);
    final destinationFile = File('${downloadsDir.path}/${document.name}');
    
    await sourceFile.copy(destinationFile.path);
  }

  List<Document> getDocumentsByCategory(String category) {
    return _documents.where((doc) => doc.category == category).toList();
  }

  List<Document> getEmployeeDocuments(String employeeId) {
    return _documents.where((doc) => 
      doc.category.contains('employee') && doc.name.contains(employeeId)
    ).toList();
  }

  Future<void> deleteDocument(String id) async {
    final document = _documents.firstWhere((doc) => doc.id == id);
    final file = File(document.url);
    
    if (await file.exists()) {
      await file.delete();
    }
    
    _documents.removeWhere((doc) => doc.id == id);
    notifyListeners();
  }
}

class Document {
  final String id;
  final String name;
  final String type;
  final String url;
  final int size;
  final DateTime uploadDate;
  final String category;
  final bool isConfidential;

  Document({
    required this.id,
    required this.name,
    required this.type,
    required this.url,
    required this.size,
    required this.uploadDate,
    required this.category,
    this.isConfidential = false,
  });
}
