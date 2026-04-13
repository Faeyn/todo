import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/todo.dart';

class ApiService {
  final String token;
  const ApiService(this.token);

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  Future<List<Todo>> getTodos() async {
    final res = await http.get(Uri.parse('$kBaseUrl/todos'), headers: _headers);
    _check(res);
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => Todo.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Todo> createTodo(String text) async {
    final res = await http.post(
      Uri.parse('$kBaseUrl/todos'),
      headers: _headers,
      body: jsonEncode({'text': text}),
    );
    _check(res, expected: 201);
    return Todo.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Todo> updateTodo(String id, {bool? done, String? text}) async {
    final body = <String, dynamic>{};
    if (done != null) body['done'] = done;
    if (text != null) body['text'] = text;

    final res = await http.patch(
      Uri.parse('$kBaseUrl/todos/$id'),
      headers: _headers,
      body: jsonEncode(body),
    );
    _check(res);
    return Todo.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> deleteTodo(String id) async {
    final res = await http.delete(
      Uri.parse('$kBaseUrl/todos/$id'),
      headers: _headers,
    );
    _check(res, expected: 204);
  }

  void _check(http.Response res, {int expected = 200}) {
    if (res.statusCode != expected) {
      throw Exception('${res.statusCode}: ${res.body.trim()}');
    }
  }
}