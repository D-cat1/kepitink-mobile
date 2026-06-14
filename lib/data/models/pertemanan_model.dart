import 'user_model.dart';

class PertemananModel {
  final int id;
  final int idUser;
  final int idTeman;
  final String status; // pending, accepted
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final UserModel? user;
  final UserModel? teman;

  PertemananModel({
    required this.id,
    required this.idUser,
    required this.idTeman,
    required this.status,
    this.createdAt,
    this.updatedAt,
    this.user,
    this.teman,
  });

  factory PertemananModel.fromJson(Map<String, dynamic> json) {
    return PertemananModel(
      id: json['id'] ?? 0,
      idUser: json['id_user'] ?? 0,
      idTeman: json['id_teman'] ?? 0,
      status: json['status'] ?? 'pending',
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

  // Helper
  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
}

class SearchUserResponse {
  final UserModel user;
  final String? friendshipStatus; // null, pending, accepted
  final bool canSendRequest;

  SearchUserResponse({
    required this.user,
    this.friendshipStatus,
    required this.canSendRequest,
  });

  factory SearchUserResponse.fromJson(Map<String, dynamic> json) {
    return SearchUserResponse(
      user: UserModel.fromJson(json['user']),
      friendshipStatus: json['friendship_status'] as String?,
      canSendRequest: json['can_send_request'] ?? false,
    );
  }
}
