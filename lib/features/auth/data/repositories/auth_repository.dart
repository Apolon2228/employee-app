import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/constants/api_constants.dart';
import '../models/user_model.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});

class AuthRepository {
  final ApiClient _client;
  
  AuthRepository(this._client);
  
  Future<AuthResponse> login(String email, String password) async {
    final response = await _client.post(
      ApiConstants.login,
      data: {
        'email': email,
        'password': password,
      },
    );
    
    return AuthResponse.fromJson(response.data as Map<String, dynamic>);
  }
  
  Future<AuthResponse> register(String email, String password, String fullName) async {
    final response = await _client.post(
      ApiConstants.register,
      data: {
        'email': email,
        'password': password,
        'full_name': fullName,
      },
    );
    
    return AuthResponse.fromJson(response.data as Map<String, dynamic>);
  }
  
  Future<UserModel> getCurrentUser() async {
    final response = await _client.get(ApiConstants.me);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }
  
  Future<AuthResponse> refreshToken() async {
    final response = await _client.post(ApiConstants.refresh);
    return AuthResponse.fromJson(response.data as Map<String, dynamic>);
  }
}
