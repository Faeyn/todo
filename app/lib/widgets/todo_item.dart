import 'package:flutter/material.dart';
import '../models/todo.dart';

class TodoItem extends StatelessWidget {
  final Todo todo;
  final ValueChanged<bool?> onToggle;
  final VoidCallback onDelete;

  const TodoItem({
    super.key,
    required this.todo,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Checkbox(value: todo.done, onChanged: onToggle),
      title: Text(
        todo.text,
        style: todo.done
            ? TextStyle(
                decoration: TextDecoration.lineThrough,
                color: theme.disabledColor,
              )
            : null,
      ),
      subtitle: Text(
        todo.done && todo.doneBy != null
            ? 'Done by ${todo.doneBy}'
            : 'Added by ${todo.createdBy}',
        style: theme.textTheme.bodySmall,
      ),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline),
        tooltip: 'Delete',
        onPressed: onDelete,
      ),
    );
  }
}
