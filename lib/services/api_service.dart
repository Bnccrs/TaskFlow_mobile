import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/task.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:8000/api';
  static const int timeoutDuration = 10; // segundos

  // Método auxiliar para obter headers padrão
  static Future<Map<String, String>> _getHeaders(
      {bool requiresAuth = false}) async {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (requiresAuth) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('auth_token');

      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  // Método auxiliar para tratar erros de autenticação
  static Future<void> _handleAuthError() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<User?> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ).timeout(Duration(seconds: timeoutDuration));

      print('Login response status: ${response.statusCode}');
      print('Login response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          final user = User.fromJson(data['data']);

          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString('auth_token', user.tokenAuth);
          await prefs.setString('user_name', user.nome);
          await prefs.setString('user_email', user.usuario);
          await prefs.setInt('user_id', user.id);

          print('Login realizado - User ID: ${user.id}');
          return user;
        }
      }
      return null;
    } catch (e) {
      print('Erro no login: $e');
      return null;
    }
  }

  static Future<Map<String, List<Task>>?> getTasks() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/tasks'),
        headers: await _getHeaders(requiresAuth: true),
      ).timeout(Duration(seconds: timeoutDuration));

      print('GetTasks response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        List<Task> tasks = (data['tasks'] as List? ?? [])
            .map((taskJson) => Task.fromJson(taskJson))
            .toList();

        List<Task> completedTasks = (data['completedTasks'] as List? ?? [])
            .map((taskJson) => Task.fromJson(taskJson))
            .toList();

        List<Task> deletedTasks = (data['deletedTasks'] as List? ?? [])
            .map((taskJson) => Task.fromJson(taskJson))
            .toList();

        return {
          'tasks': tasks,
          'completedTasks': completedTasks,
          'deletedTasks': deletedTasks,
        };
      } else if (response.statusCode == 401) {
        await _handleAuthError();
        return null;
      }
      return null;
    } catch (e) {
      print('Erro ao buscar tarefas: $e');
      return null;
    }
  }

  static Future<Task?> getTask(int id) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/tasks/$id'),
        headers: await _getHeaders(requiresAuth: true),
      ).timeout(Duration(seconds: timeoutDuration));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Task.fromJson(data);
      } else if (response.statusCode == 401) {
        await _handleAuthError();
      }
      return null;
    } catch (e) {
      print('Erro ao buscar tarefa: $e');
      return null;
    }
  }

  static Future<Task?> createTask({
    required String titulo,
    required String observacoes,
    required int prioridade,
    String? dueDate,
    bool concluido = false,
  }) async {
    try {
      final body = {
        'titulo': titulo,
        'observacoes': observacoes,
        'prioridade': prioridade,
        'concluido': concluido,
      };

      if (dueDate != null && dueDate.isNotEmpty) {
        body['due_date'] = dueDate;
      }

      print('Creating task with data: $body'); // Debug

      final response = await http.post(
        Uri.parse('$baseUrl/tasks'),
        headers: await _getHeaders(requiresAuth: true),
        body: jsonEncode(body),
      ).timeout(Duration(seconds: timeoutDuration));

      print('CreateTask response status: ${response.statusCode}');
      print('CreateTask response body: ${response.body}');

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return Task.fromJson(data);
      } else if (response.statusCode == 401) {
        await _handleAuthError();
      } else if (response.statusCode == 422) {
        print('Validation errors: ${response.body}');
      }
      return null;
    } catch (e) {
      print('Erro ao criar tarefa: $e');
      return null;
    }
  }

  static Future<Task?> updateTask({
    required int id,
    required String titulo,
    required String observacoes,
    required int prioridade,
    String? dueDate,
    bool? concluido,
  }) async {
    try {
      final body = {
        'titulo': titulo,
        'observacoes': observacoes,
        'prioridade': prioridade,
      };

      if (dueDate != null && dueDate.isNotEmpty) {
        body['due_date'] = dueDate;
      }

      if (concluido != null) {
        body['concluido'] = concluido;
      }

      print('Updating task $id with data: $body'); // Debug

      final response = await http.put(
        Uri.parse('$baseUrl/tasks/$id'),
        headers: await _getHeaders(requiresAuth: true),
        body: jsonEncode(body),
      ).timeout(Duration(seconds: timeoutDuration));

      print('UpdateTask response status: ${response.statusCode}');
      print('UpdateTask response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Task.fromJson(data);
      } else if (response.statusCode == 401) {
        await _handleAuthError();
      } else if (response.statusCode == 422) {
        print('Validation errors: ${response.body}');
      }
      return null;
    } catch (e) {
      print('Erro ao atualizar tarefa: $e');
      return null;
    }
  }

  static Future<bool> deleteTask(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/tasks/$id'),
        headers: await _getHeaders(requiresAuth: true),
      ).timeout(Duration(seconds: timeoutDuration));

      print('DeleteTask response status: ${response.statusCode}');

      if (response.statusCode == 401) {
        await _handleAuthError();
        return false;
      }

      return response.statusCode == 204 || response.statusCode == 200;
    } catch (e) {
      print('Erro ao deletar tarefa: $e');
      return false;
    }
  }

  static Future<Task?> restoreTask(int id) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/tasks/$id/restore'),
        headers: await _getHeaders(requiresAuth: true),
      ).timeout(Duration(seconds: timeoutDuration));

      print('RestoreTask response status: ${response.statusCode}');
      print('RestoreTask response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Task.fromJson(data);
      } else if (response.statusCode == 401) {
        await _handleAuthError();
      }
      return null;
    } catch (e) {
      print('Erro ao restaurar tarefa: $e');
      return null;
    }
  }

  static Future<bool> deleteTaskPermanently(int id) async {
    try {
      // Tenta primeiro a rota '/force-delete'
      final response = await http.delete(
        Uri.parse('$baseUrl/tasks/$id/force-delete'),
        headers: await _getHeaders(requiresAuth: true),
      ).timeout(Duration(seconds: timeoutDuration));

      print('DeleteTaskPermanently response status: ${response.statusCode}');
      print('DeleteTaskPermanently response body: ${response.body}');

      if (response.statusCode == 401) {
        await _handleAuthError();
        return false;
      }

      // Se a rota '/force-delete' não existir (404), tenta a rota alternativa
      if (response.statusCode == 404) {
        print('Rota force-delete não encontrada, tentando rota alternativa...');

        final alternativeResponse = await http.delete(
          Uri.parse('$baseUrl/tasks/$id/permanent'),
          headers: await _getHeaders(requiresAuth: true),
        ).timeout(Duration(seconds: timeoutDuration));

        print('Alternative route response status: ${alternativeResponse
            .statusCode}');

        if (alternativeResponse.statusCode == 401) {
          await _handleAuthError();
          return false;
        }

        return alternativeResponse.statusCode == 204 ||
            alternativeResponse.statusCode == 200;
      }

      return response.statusCode == 204 || response.statusCode == 200;
    } catch (e) {
      print('Erro ao excluir tarefa permanentemente: $e');
      return false;
    }
  }

  static Future<bool> logout() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('auth_token');

      if (token != null) {
        try {
          await http.post(
            Uri.parse('$baseUrl/logout'),
            headers: await _getHeaders(requiresAuth: true),
          ).timeout(Duration(seconds: 5)); // Timeout menor para logout
        } catch (e) {
          print('Erro na requisição de logout (ignorado): $e');
        }
      }

      await prefs.clear();
      return true;
    } catch (e) {
      print('Erro no logout: $e');
      return false;
    }
  }
}