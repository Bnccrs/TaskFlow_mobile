import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../models/task.dart';
import 'login_screen.dart';
import 'task_form_screen.dart';
import 'task_details_screen.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, List<Task>>? initialData;

  HomeScreen({this.initialData});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  List<Task> tasks = [];
  List<Task> completedTasks = [];
  List<Task> deletedTasks = [];
  bool _isLoading = false;
  String userName = '';

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserData();

    // Se recebeu dados iniciais, usa eles
    if (widget.initialData != null) {
      tasks = widget.initialData!['tasks'] ?? [];
      completedTasks = widget.initialData!['completedTasks'] ?? [];
      deletedTasks = widget.initialData!['deletedTasks'] ?? [];
    } else {
      _loadTasks();
    }
  }

  void _loadUserData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      userName = prefs.getString('user_name') ?? 'Usuário';
    });
  }

  void _loadTasks() async {
    setState(() {
      _isLoading = true;
    });

    final taskData = await ApiService.getTasks();

    setState(() {
      _isLoading = false;
      if (taskData != null) {
        tasks = taskData['tasks'] ?? [];
        completedTasks = taskData['completedTasks'] ?? [];
        deletedTasks = taskData['deletedTasks'] ?? [];
      }
    });
  }

  void _navigateToTaskForm({Task? task, bool isEditing = false}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TaskFormScreen(
          task: task,
          isEditing: isEditing,
        ),
      ),
    );

    if (result == true) {
      _loadTasks();
    }
  }

  void _deleteTask(Task task) async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Excluir Tarefa'),
          content: Text('Deseja realmente excluir "${task.titulo}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();

                final success = await ApiService.deleteTask(task.id);

                if (success) {
                  _showMessage('Tarefa excluída com sucesso!', Colors.green);
                  _loadTasks();
                } else {
                  _showMessage('Erro ao excluir tarefa', Colors.red);
                }
              },
              child: Text('Excluir', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _restoreTask(Task task) async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Restaurar Tarefa'),
          content: Text('Deseja restaurar a tarefa "${task.titulo}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();

                final result = await ApiService.restoreTask(task.id);

                if (result != null) {
                  _showMessage('Tarefa restaurada com sucesso!', Colors.green);
                  _loadTasks();
                } else {
                  _showMessage('Erro ao restaurar tarefa', Colors.red);
                }
              },
              child: Text('Restaurar', style: TextStyle(color: Colors.blue)),
            ),
          ],
        );
      },
    );
  }

  void _deleteTaskPermanently(Task task) async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Excluir Permanentemente'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Esta ação não pode ser desfeita!'),
              SizedBox(height: 8),
              Text(
                'Deseja realmente excluir permanentemente a tarefa "${task.titulo}"?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();

                final success = await ApiService.deleteTaskPermanently(task.id);

                if (success) {
                  _showMessage('Tarefa excluída permanentemente!', Colors.green);
                  _loadTasks();
                } else {
                  _showMessage('Erro ao excluir tarefa permanentemente', Colors.red);
                }
              },
              child: Text(
                'Excluir Permanentemente',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showMessage(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
      ),
    );
  }

  void _logout() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Sair'),
          content: Text('Deseja realmente sair da aplicação?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await ApiService.logout();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => LoginScreen()),
                );
              },
              child: Text('Sair', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('TaskFlow', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.blue,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadTasks,
            icon: Icon(Icons.refresh, color: Colors.white),
          ),
          IconButton(
            onPressed: _logout,
            icon: Icon(Icons.exit_to_app, color: Colors.white),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            Tab(
              icon: Icon(Icons.pending_actions),
              text: 'Pendentes (${tasks.length})',
            ),
            Tab(
              icon: Icon(Icons.check_circle),
              text: 'Concluídas (${completedTasks.length})',
            ),
            Tab(
              icon: Icon(Icons.delete),
              text: 'Lixeira (${deletedTasks.length})',
            ),
          ],
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // Header com saudação
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Olá, $userName!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Você tem ${tasks.length} tarefas pendentes',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),

          // TabView
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tarefas Pendentes
                _buildTaskList(tasks, isPending: true),
                // Tarefas Concluídas
                _buildTaskList(completedTasks, isCompleted: true),
                // Tarefas Deletadas
                _buildTaskList(deletedTasks, isDeleted: true),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToTaskForm(),
        backgroundColor: Colors.blue,
        child: Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildTaskList(List<Task> taskList, {
    bool isPending = false,
    bool isCompleted = false,
    bool isDeleted = false,
  }) {
    if (taskList.isEmpty) {
      String message = 'Nenhuma tarefa encontrada';
      IconData icon = Icons.task_alt;

      if (isPending) {
        message = 'Nenhuma tarefa pendente';
        icon = Icons.pending_actions;
      } else if (isCompleted) {
        message = 'Nenhuma tarefa concluída';
        icon = Icons.check_circle_outline;
      } else if (isDeleted) {
        message = 'Lixeira vazia';
        icon = Icons.delete_outline;
      }

      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: taskList.length,
      itemBuilder: (context, index) {
        return TaskCard(
          task: taskList[index],
          isPending: isPending,
          isCompleted: isCompleted,
          isDeleted: isDeleted,
          onEdit: (task) => _navigateToTaskForm(task: task, isEditing: true),
          onDelete: (task) => _deleteTask(task),
          onRestore: (task) => _restoreTask(task),
          onDeletePermanently: (task) => _deleteTaskPermanently(task),
          onRefresh: () => _loadTasks(),
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}

class TaskCard extends StatelessWidget {
  final Task task;
  final bool isPending;
  final bool isCompleted;
  final bool isDeleted;
  final Function(Task) onEdit;
  final Function(Task) onDelete;
  final Function(Task) onRestore;
  final Function(Task) onDeletePermanently;
  final VoidCallback onRefresh;

  const TaskCard({
    required this.task,
    this.isPending = false,
    this.isCompleted = false,
    this.isDeleted = false,
    required this.onEdit,
    required this.onDelete,
    required this.onRestore,
    required this.onDeletePermanently,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Navega para tela de detalhes ao tocar na tarefa
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TaskDetailsScreen(task: task),
          ),
        ).then((result) {
          // Atualiza a lista se algo foi modificado
          if (result == true) {
            onRefresh();
          }
        });
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          task.titulo,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                            decoration: isCompleted ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: task.prioridadeColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: task.prioridadeColor,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          task.prioridadeText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: task.prioridadeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  if (task.observacoes.isNotEmpty)
                    Text(
                      task.observacoes,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        decoration: isCompleted ? TextDecoration.lineThrough : null,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (task.dueDate != null) ...[
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Vencimento: ${task.formattedDueDate}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            decoration: isCompleted ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        Spacer(),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 12,
                          color: Colors.grey[400],
                        ),
                      ],
                    ),
                  ] else ...[
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Spacer(),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 12,
                          color: Colors.grey[400],
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Botões de ação
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.grey[200]!, width: 1),
                ),
              ),
              child: Row(
                children: _buildActionButtons(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActionButtons(BuildContext context) {
    List<Widget> buttons = [];

    if (isPending) {
      buttons.addAll([
        Expanded(
          child: TextButton.icon(
            onPressed: () => _toggleComplete(context, task, true),
            icon: Icon(Icons.check, color: Colors.green, size: 16),
            label: Text('Concluir', style: TextStyle(color: Colors.green)),
          ),
        ),
        Container(width: 1, height: 40, color: Colors.grey[200]),
        Expanded(
          child: TextButton.icon(
            onPressed: () => onEdit(task),
            icon: Icon(Icons.edit, color: Colors.blue, size: 16),
            label: Text('Editar', style: TextStyle(color: Colors.blue)),
          ),
        ),
        Container(width: 1, height: 40, color: Colors.grey[200]),
        Expanded(
          child: TextButton.icon(
            onPressed: () => onDelete(task),
            icon: Icon(Icons.delete, color: Colors.red, size: 16),
            label: Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ),
      ]);
    } else if (isCompleted) {
      buttons.addAll([
        Expanded(
          child: TextButton.icon(
            onPressed: () => _toggleComplete(context, task, false),
            icon: Icon(Icons.undo, color: Colors.orange, size: 16),
            label: Text('Restaurar', style: TextStyle(color: Colors.orange)),
          ),
        ),
        Container(width: 1, height: 40, color: Colors.grey[200]),
        Expanded(
          child: TextButton.icon(
            onPressed: () => onDelete(task),
            icon: Icon(Icons.delete, color: Colors.red, size: 16),
            label: Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ),
      ]);
    } else if (isDeleted) {
      buttons.addAll([
        Expanded(
          child: TextButton.icon(
            onPressed: () => onRestore(task),
            icon: Icon(Icons.restore, color: Colors.blue, size: 16),
            label: Text('Restaurar', style: TextStyle(color: Colors.blue)),
          ),
        ),
        Container(width: 1, height: 40, color: Colors.grey[200]),
        Expanded(
          child: TextButton.icon(
            onPressed: () => onDeletePermanently(task),
            icon: Icon(Icons.delete_forever, color: Colors.red, size: 16),
            label: Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ),
      ]);
    }

    return buttons;
  }

  void _toggleComplete(BuildContext context, Task task, bool complete) async {
    final result = await ApiService.updateTask(
      id: task.id,
      titulo: task.titulo,
      observacoes: task.observacoes,
      prioridade: task.prioridade,
      dueDate: task.dueDate,
      concluido: complete,
    );

    if (result != null) {
      _showMessage(
        context,
        complete ? 'Tarefa concluída!' : 'Tarefa reaberta!',
        Colors.green,
      );
      onRefresh();
    } else {
      _showMessage(context, 'Erro ao atualizar tarefa', Colors.red);
    }
  }

  void _showMessage(BuildContext context, String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: Duration(seconds: 2),
      ),
    );
  }
}