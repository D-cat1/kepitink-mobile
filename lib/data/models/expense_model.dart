import 'category_model.dart';

class ExpenseModel {
  final int id;
  final int idUser;
  final int idKategori;
  final DateTime tanggalPengeluaran;
  final double total;
  final String? description;
  final String tujuan;
  final String metodePembayaran;
  final String status;
  final CategoryModel? kategori;
  final DateTime? createdAt;

  ExpenseModel({
    required this.id,
    required this.idUser,
    required this.idKategori,
    required this.tanggalPengeluaran,
    required this.total,
    this.description,
    required this.tujuan,
    required this.metodePembayaran,
    required this.status,
    this.kategori,
    this.createdAt,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] ?? 0,
      idUser: json['id_user'] ?? 0,
      idKategori: json['id_kategori'] ?? 0,
      tanggalPengeluaran: DateTime.parse(json['tanggal_pengeluaran']).toLocal(),
      total: double.tryParse(json['total'].toString()) ?? 0,
      description: json['description'],
      tujuan: json['tujuan'] ?? '',
      metodePembayaran: json['metode_pembayaran'] ?? '',
      status: json['status'] ?? '',
      kategori: json['kategori'] != null
          ? CategoryModel.fromJson(json['kategori'])
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }
}
