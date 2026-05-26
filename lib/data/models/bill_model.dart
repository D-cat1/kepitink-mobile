import 'package:flutter/material.dart';
import 'category_model.dart';

class BillModel {
  final int id;
  final int idUser;
  final int kategoriId;
  final String nama;
  final double nominal;
  final DateTime jatuhTempo;
  final String status;
  final String metodePembayaran;
  final String pengulangan;
  final String? catatan;
  final CategoryModel? kategoriTagihan;
  final DateTime? createdAt;

  BillModel({
    required this.id,
    required this.idUser,
    required this.kategoriId,
    required this.nama,
    required this.nominal,
    required this.jatuhTempo,
    required this.status,
    required this.metodePembayaran,
    required this.pengulangan,
    this.catatan,
    this.kategoriTagihan,
    this.createdAt,
  });

  factory BillModel.fromJson(Map<String, dynamic> json) {
    return BillModel(
      id: json['id'] ?? 0,
      idUser: json['id_user'] ?? 0,
      kategoriId: json['kategori'] ?? 0,
      nama: json['nama'] ?? '',
      nominal: double.tryParse(json['nominal'].toString()) ?? 0,
      jatuhTempo: DateTime.parse(json['jatuh_tempo']).toLocal(),
      status: json['status'] ?? '',
      metodePembayaran: json['metode_pembayaran'] ?? '',
      pengulangan: json['pengulangan'] ?? 'sekali_bayar',
      catatan: json['catatan'],
      kategoriTagihan: json['kategori_tagihan'] != null
          ? CategoryModel.fromJson(json['kategori_tagihan'])
          : null,
      createdAt:
          json['created_at'] != null ? DateTime.parse(json['created_at']).toLocal() : null,
    );
  }

  bool get isBelumDibayar => status == 'belum_dibayar' || status == 'terlambat';
  bool get isBulanan => pengulangan == 'bulanan';
  bool get isTahunan => pengulangan == 'tahunan';
  bool get isSekali => pengulangan == 'sekali_bayar';

  Color get color => kategoriTagihan?.color ?? const Color(0xFF757575);
  String get emoji => kategoriTagihan?.emoji ?? '';
  String get kategoriNama => kategoriTagihan?.nama ?? 'Tanpa Kategori';
}
