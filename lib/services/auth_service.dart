  import 'dart:convert';
  import 'package:http/http.dart' as http;

  class AuthService {
    final String baseUrl = 'http://127.0.0.1:8000/api/user';

    Future<Map<String, dynamic>> login(String email, String password) async {
      final url = Uri.parse('$baseUrl/login');

      try {
        final response = await http.post(
          url,
          headers: {
            'Accept': 'application/json',
          },
          body: {
            'email': email,
            'password': password,
          },
        );

        if (response.statusCode == 200) {
          return jsonDecode(response.body);
        } else {
          final error = jsonDecode(response.body);
          throw Exception(error['message'] ?? 'Login gagal');
        }
      } catch (e) {
        throw Exception('Terjadi kesalahan: $e');
      }
    }

    Future<Map<String, dynamic>> register(
  String name,
  String email,
  String password,
  String noTelepon,
) async {
  final url = Uri.parse('$baseUrl/register');

  try {
    final response = await http.post(
      url,
      headers: {
        'Accept': 'application/json',
      },
      body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password, // tambahan ini
        'no_telepon': noTelepon,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Registrasi gagal');
    }
  } catch (e) {
    throw Exception('Terjadi kesalahan: $e');
  }
}

  }
