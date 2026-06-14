class NotifikasiModel {
  final int id;
  final int idUser;
  final String judul;
  final String pesan;
  final String tipe;
  final Map<String, dynamic>? data;
  final DateTime? dibacaAt;
  final DateTime createdAt;

  NotifikasiModel({
    required this.id,
    required this.idUser,
    required this.judul,
    required this.pesan,
    required this.tipe,
    this.data,
    this.dibacaAt,
    required this.createdAt,
  });

  bool get sudahDibaca => dibacaAt != null;

  factory NotifikasiModel.fromJson(Map<String, dynamic> json) {
    return NotifikasiModel(
      id: json['id'],
      idUser: json['id_user'],
      judul: json['judul'],
      pesan: json['pesan'],
      tipe: json['tipe'] ?? '',
      data: json['data'] != null
          ? Map<String, dynamic>.from(json['data'])
          : null,
      dibacaAt: json['dibaca_at'] != null
          ? DateTime.parse(json['dibaca_at'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
