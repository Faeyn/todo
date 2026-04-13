import 'package:flutter/foundation.dart';
import '../models/todo.dart';
import '../services/api_service.dart';
import '../services/ws_service.dart';

enum LoadState { idle, loading, error }

class TodoProvider extends ChangeNotifier {
  final String token;

  TodoProvider(this.token) {
    _api = ApiService(token);
    _ws = WsService(token: token, onUpdated: _onWsUpdated);
    _ws.connect();
    fetchTodos();
  }

  late final ApiService _api;
  late final WsService _ws;

  List<Todo> _todos = [];
  LoadState _state = LoadState.idle;
  String? _error;

  List<Todo> get todos => _todos;
  LoadState get state => _state;
  String? get error => _error;

  // ── Fetch ──────────────────────────────────────────────────────────────────

  Future<void> fetchTodos() async {
    _state = LoadState.loading;
    _error = null;
    notifyListeners();
    try {
      _todos = await _api.getTodos();
      _state = LoadState.idle;
    } catch (e) {
      _error = e.toString();
      _state = LoadState.error;
    }
    notifyListeners();
  }

  // ── Mutations ──────────────────────────────────────────────────────────────

  Future<void> addTodo(String text) async {
    final todo = await _api.createTodo(text);
    _todos.add(todo);
    notifyListeners();
  }

  Future<void> toggleDone(Todo todo) async {
    final updated = await _api.updateTodo(todo.id, done: !todo.done);
    _replaceTodo(updated);
    notifyListeners();
  }

  Future<void> deleteTodo(String id) async {
    await _api.deleteTodo(id);
    _todos.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  // ── WebSocket ──────────────────────────────────────────────────────────────

  void _onWsUpdated() {
    // Silently refresh the list when another device makes a change.
    _api.getTodos().then((list) {
      _todos = list;
      notifyListeners();
    }).catchError((_) {
      // Network blip — ignore, user can pull-to-refresh.
    });
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _replaceTodo(Todo updated) {
    final idx = _todos.indexWhere((t) => t.id == updated.id);
    if (idx != -1) _todos[idx] = updated;
  }

  @override
  void dispose() {
    _ws.dispose();
    super.dispose();
  }
}
