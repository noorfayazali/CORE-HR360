// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'document.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Document _$DocumentFromJson(Map<String, dynamic> json) => Document(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      url: json['url'] as String,
      size: (json['size'] as num).toInt(),
      uploadDate: DateTime.parse(json['uploadDate'] as String),
      category: json['category'] as String,
      isConfidential: json['isConfidential'] as bool? ?? false,
    );

Map<String, dynamic> _$DocumentToJson(Document instance) => <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'type': instance.type,
      'url': instance.url,
      'size': instance.size,
      'uploadDate': instance.uploadDate.toIso8601String(),
      'category': instance.category,
      'isConfidential': instance.isConfidential,
    };
