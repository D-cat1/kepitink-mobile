import 'user_model.dart';

class HutangModel {
  final int id;
  final int idUser;
  final int? idTeman;
  final String nama;
  final double jumlah;
  final DateTime tanggalPinjaman;
  final String status; // belum_lunas, lunas, terlambat
  final String metodePembayaran; // Qris, Bank, Dana, Gopay, Cash
  final String? catatan;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final UserModel? user;
  final UserModel? teman;

  HutangModel({
    required this.id,
    required this.idUser,
    this.idTeman,
    required this.nama,
    required this.jumlah,
    required this.tanggalPinjaman,
    required this.status,
    required this.metodePembayaran,
    this.catatan,
    this.createdAt,
    this.updatedAt,
    this.user,
    this.teman,
  });

  factory HutangModel.fromJson(Map<String, dynamic> json) {
    return HutangModel(
      id: json['id'] ?? 0,
      idUser: json['id_user'] ?? 0,
      idTeman: json['id_teman'],
      nama: json['nama'] ?? '',
      jumlah: double.tryParse(json['jumlah'].toString()) ?? 0,
      tanggalPinjaman: DateTime.parse(json['tanggal_pinjaman']).toLocal(),
      status: json['status'] ?? 'belum_lunas',
      metodePembayaran: json['metode_pembayaran'] ?? '',
      catatan: json['catatan'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at']).toLocal()
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at']).toLocal()
          : null,
      user: json['user'] != null ? UserModel.fromJson(json['user']) : null,
      teman: json['teman'] != null ? UserModel.fromJson(json['teman']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_teman': idTeman,
      'nama': nama,
      'jumlah': jumlah,
      'tanggal_pinjaman': tanggalPinjaman.toIso8601String().split('T')[0],
      'metode_pembayaran': metodePembayaran,
      'catatan': catatan,
    };
  }

  Map<String, dynamic> toJsonUpdate() {
    return {
      'jumlah': jumlah,
      'tanggal_pinjaman': tanggalPinjaman.toIso8601String().split('T')[0],
      'metode_pembayaran': metodePembayaran,
      'status': status,
      'catatan': catatan,
    };
  }

  // Helper methods
  bool get isBelumLunas => status == 'belum_lunas' || status == 'terlambat';
  bool get isLunas => status == 'lunas';
  bool get isTerlambat => status == 'terlambat';

  String get statusLabel {
    switch (status) {
      case 'belum_lunas':
        return 'Belum Lunas';
      case 'lunas':
        return 'Lunas';
      case 'terlambat':
        return 'Terlambat';
      default:
        return status;
    }
  }

  String get metodePembayaranLabel {
    switch (metodePembayaran) {
      case 'Qris':
        return 'QRIS';
      case 'Bank':
        return 'Transfer Bank';
      case 'Dana':
        return 'Dana';
      case 'Gopay':
        return 'GoPay';
      case 'Cash':
        return 'Tunai';
      default:
        return metodePembayaran;
    }
  }
}
