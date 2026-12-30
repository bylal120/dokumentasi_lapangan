import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/foto_dokumentasi.dart';
import '../repositories/dokumentasi_repository.dart';
import '../services/kamera_service.dart';
import '../services/penyimpanan_service.dart';

class DokumentasiProvider extends ChangeNotifier {
  DokumentasiProvider({
    DokumentasiRepository? repository,
    KameraService? kameraService,
    PenyimpananService? penyimpananService,
  })  : _repository = repository ?? DokumentasiRepository(),
        _kameraService = kameraService ?? KameraService(),
        _penyimpanan = penyimpananService ?? PenyimpananService();

  final DokumentasiRepository _repository;
  final KameraService _kameraService;
  final PenyimpananService _penyimpanan;

  List<FotoDokumentasi> _daftar = [];
  List<FotoDokumentasi> get daftar => List.unmodifiable(_daftar);

  bool _memuat = false;
  bool get memuat => _memuat;

  // Kompatibilitas dengan GaleriScreen Pertemuan 10.
  List<FotoDokumentasi> get daftarFoto => daftar;
  bool get sedangMemuat => _memuat;
  bool get kosong => _daftar.isEmpty;

  Future<void> muat() async {
    _memuat = true;
    notifyListeners();
    _daftar = await _repository.getAll();
    _memuat = false;
    notifyListeners();
  }

  Future<void> tambah(FotoDokumentasi foto) async {
    await _repository.insert(foto);
    await muat();
  }

  Future<void> perbarui(FotoDokumentasi foto) async {
    await _repository.update(foto);
    await muat();
  }

  Future<void> hapus(FotoDokumentasi foto) async {
    await _repository.delete(foto.id);
    final daftarPath = <String>{
      foto.pathFoto,
      if (foto.pathPermanen != null) foto.pathPermanen!,
    };
    for (final path in daftarPath) {
      if (path.isEmpty) continue;
      final berkas = File(path);
      if (await berkas.exists()) {
        await berkas.delete();
      }
    }
    await muat();
  }

  /// Dipakai GaleriScreen (swipe/long press). Item dikeluarkan dari daftar
  /// lebih dulu agar Dismissible tidak error.
  Future<void> hapusFoto(String id) async {
    final indeks = _daftar.indexWhere((f) => f.id == id);
    if (indeks == -1) return;
    final foto = _daftar[indeks];
    _daftar = List.of(_daftar)..removeAt(indeks);
    notifyListeners();
    await hapus(foto);
  }

  Future<bool> tambahDariKamera() =>
      _ambilDanSimpan(_kameraService.ambilDariKamera);

  Future<bool> tambahDariGaleri() =>
      _ambilDanSimpan(_kameraService.pilihDariGaleri);

  Future<bool> _ambilDanSimpan(Future<String?> Function() ambilFoto) async {
    _memuat = true;
    notifyListeners();
    try {
      final path = await ambilFoto();
      if (path == null) return false; // pengguna membatalkan
      final dasar = FotoDokumentasi.dariPath(path);
      final permanen = await _penyimpanan.salinPermanen(path, dasar.id);
      await _repository.insert(dasar.copyWith(pathPermanen: permanen));
      return true;
    } finally {
      await muat();
    }
  }

  Future<void> cari(String kataKunci) async {
    _daftar = kataKunci.trim().isEmpty
        ? await _repository.getAll()
        : await _repository.search(kataKunci.trim());
    notifyListeners();
  }

  Future<void> urutkan({required bool terbaruDulu}) async {
    _daftar = await _repository.getAllTerurut(terbaruDulu: terbaruDulu);
    notifyListeners();
  }

  Future<void> imporDataContoh() async {
    final sekarang = DateTime.now();
    await _repository.insertBatch([
      FotoDokumentasi(
        id: 'contoh-1',
        pathFoto: '',
        judul: 'Contoh: Gerbang Kampus',
        keterangan: 'Data contoh hasil impor batch',
        waktuAmbil: sekarang,
      ),
      FotoDokumentasi(
        id: 'contoh-2',
        pathFoto: '',
        judul: 'Contoh: Ruang Praktikum',
        keterangan: 'Data contoh hasil impor batch',
        waktuAmbil: sekarang.subtract(const Duration(minutes: 5)),
      ),
    ]);
    await muat();
  }
}