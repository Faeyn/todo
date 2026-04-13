import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../services/auth_service.dart';
import '../widgets/todo_item.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  final _addCtrl = TextEditingController();
  final _addFocus = FocusNode();

  @override
  void dispose() {
    _addCtrl.dispose();
    _addFocus.dispose();
    super.dispose();
  }

  Future<void> _addTodo() async {
    final text = _addCtrl.text.trim();
    if (text.isEmpty) return;

    _addCtrl.clear();
    try {
      await context.read<TodoProvider>().addTodo(text);
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  Future<void> _toggleTodo(int index) async {
    final provider = context.read<TodoProvider>();
    try {
      await provider.toggleDone(provider.todos[index]);
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  Future<void> _deleteTodo(String id) async {
    try {
      await context.read<TodoProvider>().deleteTodo(id);
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Todo'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              child: Text(
                auth.username ?? '',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () => context.read<AuthService>().logout(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildList()),
          _buildAddBar(),
        ],
      ),
    );
  }

  Widget _buildList() {
    return Consumer<TodoProvider>(
      builder: (context, provider, _) {
        if (provider.state == LoadState.loading && provider.todos.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.state == LoadState.error && provider.todos.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(provider.error ?? 'Something went wrong'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: provider.fetchTodos,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (provider.todos.isEmpty) {
          return const Center(child: Text('Nothing to do yet.'));
        }
        return RefreshIndicator(
          onRefresh: provider.fetchTodos,
          child: ListView.separated(
            itemCount: provider.todos.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final todo = provider.todos[i];
              return TodoItem(
                key: ValueKey(todo.id),
                todo: todo,
                onToggle: (_) => _toggleTodo(i),
                onDelete: () => _deleteTodo(todo.id),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildAddBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _addCtrl,
                focusNode: _addFocus,
                decoration: const InputDecoration(
                  hintText: 'Add a task...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addTodo(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              icon: const Icon(Icons.add),
              onPressed: _addTodo,
            ),
          ],
        ),
      ),
    );
  }
}