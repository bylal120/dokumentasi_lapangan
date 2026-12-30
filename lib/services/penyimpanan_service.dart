import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Menyalin foto hasil tangkapan ke penyimpanan permanen aplikasi.
class PenyimpananService {
  Future<String> salinPermanen(String pathAsal, String id) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(dir.path, 'foto_dokumentasi'));
    if (!await folder.exists()) await folder.create(recursive: true);
    final tujuan = p.join(folder.path, '$id${p.extension(pathAsal)}');
    await File(pathAsal).copy(tujuan);
    return tujuan;
  }
}