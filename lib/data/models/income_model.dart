import 'package:flutter/material.dart';

class IncomeModel {
  final int id;
  final int idUser;
  final DateTime tanggal;
  final String jenis;
  final double total;
  final String metodePembayaran;
  final String status;
  final String? deskripsi;
  final DateTime? createdAt;

  IncomeModel({
    required this.id,
    required this.idUser,
    required this.tanggal,
    required this.jenis,
    required this.total,
    required this.metodePembayaran,
    required this.status,
    this.deskripsi,
    this.createdAt,
  });

  factory IncomeModel.fromJson(Map<String, dynamic> json) {
    return IncomeModel(
      id: json['id'] ?? 0,
      idUser: json['id_user'] ?? 0,
      tanggal: DateTime.parse(json['tanggal']).toLocal(),
      jenis: json['jenis'] ?? '',
      total: double.tryParse(json['total'].toString()) ?? 0,
      metodePembayaran: json['metode_pembayaran'] ?? '',
      status: json['status'] ?? '',
      deskripsi: json['deskripsi'],
      createdAt:
          json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
    );
  }

  static const _emojiMap = {
    'gaji': '💰',
    'bonus': '🎁',
    'penjualan': '🛒',
    'investasi': '📈',
    'lain-lain': '📦',
  };

  static const _colorMap = {
    'gaji': '#22c55e',
    'bonus': '#f59e0b',
    'penjualan': '#3b82f6',
    'investasi': '#8b5cf6',
    'lain-lain': '#78716c',
  };

  String get emoji => _emojiMap[jenis.toLowerCase()] ?? '📦';

  Color get color {
    final hex = (_colorMap[jenis.toLowerCase()] ?? '#78716c').replaceFirst('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  String get jenisCapitalized =>
      jenis.isEmpty ? '' : '${jenis[0].toUpperCase()}${jenis.substring(1)}';
}
