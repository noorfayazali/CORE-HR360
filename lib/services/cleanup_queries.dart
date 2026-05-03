import 'dart:io';

void main() async {
  final libDir = Directory(r'c:\Users\My\Desktop\hr360\lib\services');
  final files = libDir.listSync(recursive: true).whereType<File>().toList();

  for (final file in files) {
    if (!file.path.endsWith('.dart')) continue;
    var content = await file.readAsString();
    var modified = false;

    final regex = RegExp(r'\s*if \(\w+ == null\) return \[\]; // Added null check');
    if (regex.hasMatch(content)) {
      content = content.replaceAll(regex, '');
      modified = true;
    }

    if (modified) {
      await file.writeAsString(content);
    }
  }
  // print('Done removing invalid null checks');
}
