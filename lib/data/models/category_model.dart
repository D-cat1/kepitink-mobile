import 'package:flutter/material.dart';

class CategoryModel {
  final int id;
  final int idUser;
  final String nama;
  final String? emoji;
  final String? warna;
  final String? deskripsi;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  CategoryModel({
    required this.id,
    required this.idUser,
    required this.nama,
    this.emoji,
    this.warna,
    this.deskripsi,
    this.createdAt,
    this.updatedAt,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] ?? 0,
      idUser: json['id_user'] ?? 0,
      nama: json['nama'] ?? '',
      emoji: json['emoji'],
      warna: json['warna'],
      deskripsi: json['deskripsi'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,
    );
  }

  /// Parse hex color string to Color, fallback to grey
  Color get color {
    if (warna == null || warna!.isEmpty) return const Color(0xFF757575);
    try {
      final hex = warna!.replaceFirst('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return const Color(0xFF757575);
    }
  }
}
