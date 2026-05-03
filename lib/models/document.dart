import 'package:json_annotation/json_annotation.dart';

part 'document.g.dart';

@JsonSerializable()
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

  factory Document.fromJson(Map<String, dynamic> json) =>
      _$DocumentFromJson(json);

  Map<String, dynamic> toJson() => _$DocumentToJson(this);
}
