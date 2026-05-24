import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/api_service.dart';
import '../screens/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TaskFormScreen extends StatefulWidget {
  final Task? task;
  final bool isEditing;

  const TaskFormScreen({Key? key, this.task, required this.isEditing}) : super(key: key);

  @override
  _TaskFormScreenState createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _observacoesController = TextEditingController();
  DateTime? _dueDate;
  int _prioridade = 3; // Valor padrão: Média
  int? _userId; // Mudança: permitir null
  bool _isLoading = false;
  bool _userDataLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadUserData().then((_) {
      if (widget.task != null) {
        _tituloController.text = widget.task!.titulo;
        _observacoesController.text = widget.task!.observacoes;
        _prioridade = widget.task!.prioridade;

        if (widget.task!.dueDate != null) {
          try {
            _dueDate = DateTime.parse(widget.task!.dueDate!);
          } catch (e) {
            print('Erro ao parsear data: $e');
          }
        }
      }
    });
  }

  Future<void> _loadUserData() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      final token = prefs.getString('auth_token');

      print('Dados carregados - User ID: $userId, Token existe: ${token != null}'); // Debug

      setState(() {
        _userId = userId;
        _userDataLoaded = true;
      });

      // Verificar se os dados são válidos
      if (userId == null || token == null) {
        _showErrorMessage('Sessão expirada. Redirecionando para login...');
        _redirectToLogin();
      }
    } catch (e) {
      print('Erro ao carregar dados do usuário: $e');
      setState(() {
        _userDataLoaded = true;
      });
      _showErrorMessage('Erro ao carregar dados da sessão');
    }
  }

  void _redirectToLogin() {
    Future.delayed(Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => LoginScreen()),
              (route) => false,
        );
      }
    });
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _observacoesController.dispose();
    super.dispose();
  }

  Future<void> _selectDueDate() async {
    try {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: _dueDate ?? DateTime.now(),
        firstDate: DateTime.now(),
        lastDate: DateTime(2100),
        helpText: 'Selecionar data de vencimento',
        cancelText: 'Cancelar',
        confirmText: 'Confirmar',
      );

      if (picked != null) {
        setState(() {
          _dueDate = picked;
        });
      }
    } catch (e) {
      print('Erro ao abrir date picker: $e');
      _showErrorMessage('Erro ao abrir seletor de data');
    }
  }

  void _clearDate() {
    setState(() {
      _dueDate = null;
    });
  }

  String _getPrioridadeText(int prioridade) {
    switch (prioridade) {
      case 1: return 'Muito Baixa';
      case 2: return 'Baixa';
      case 3: return 'Média';
      case 4: return 'Alta';
      case 5: return 'Muito Alta';
      default: return 'Média';
    }
  }

  void _saveTask() async {
    if (!_userDataLoaded) {
      _showErrorMessage('Aguarde enquanto carregamos seus dados...');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Verificação mais robusta
    if (_userId == null) {
      _showErrorMessage('Sessão expirada. Redirecionando para login...');
      _redirectToLogin();
      return;
    }

    // Verificar token também
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');

    if (token == null) {
      _showErrorMessage('Token de autenticação inválido. Redirecionando...');
      _redirectToLogin();
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      String? dueDateString = _dueDate?.toIso8601String().split('T')[0];

      dynamic result;

      if (widget.isEditing && widget.task != null) {
        result = await ApiService.updateTask(
          id: widget.task!.id,
          titulo: _tituloController.text.trim(),
          observacoes: _observacoesController.text.trim(),
          prioridade: _prioridade,
          dueDate: dueDateString,
        );
      } else {
        result = await ApiService.createTask(
          titulo: _tituloController.text.trim(),
          observacoes: _observacoesController.text.trim(),
          prioridade: _prioridade,
          dueDate: dueDateString,
        );
      }

      setState(() {
        _isLoading = false;
      });

      if (result != null) {
        _showSuccessMessage(
            widget.isEditing ? 'Tarefa editada com sucesso!' : 'Tarefa criada com sucesso!'
        );
        Navigator.of(context).pop(true);
      } else {
        _showErrorMessage('Erro ao ${widget.isEditing ? 'editar' : 'criar'} tarefa. Verifique sua conexão ou faça login novamente.');

        // Se for erro de autenticação, redirecionar
        SharedPreferences checkPrefs = await SharedPreferences.getInstance();
        if (checkPrefs.getString('auth_token') == null) {
          _redirectToLogin();
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print('Erro ao salvar tarefa: $e');
      _showErrorMessage('Erro inesperado. Tente novamente.');
    }
  }

  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  void _showSuccessMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Editar Tarefa' : 'Nova Tarefa',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.blue,
        iconTheme: IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Formulário
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Indicador de carregamento
                    if (!_userDataLoaded) ...[
                      Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 16),
                              Text('Carregando seus dados...'),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      // Campo Título
                      Card(
                        elevation: 2,
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: TextFormField(
                            controller: _tituloController,
                            decoration: InputDecoration(
                              labelText: 'Título da Tarefa *',
                              hintText: 'Ex: Finalizar relatório',
                              border: InputBorder.none,
                              prefixIcon: Icon(Icons.title, color: Colors.blue),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Por favor, insira um título';
                              }
                              if (value.trim().length < 3) {
                                return 'O título deve ter pelo menos 3 caracteres';
                              }
                              return null;
                            },
                            maxLength: 255,
                          ),
                        ),
                      ),
                      SizedBox(height: 16),

                      // Campo Observações
                      Card(
                        elevation: 2,
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: TextFormField(
                            controller: _observacoesController,
                            decoration: InputDecoration(
                              labelText: 'Observações',
                              hintText: 'Descreva detalhes da tarefa...',
                              border: InputBorder.none,
                              prefixIcon: Icon(Icons.notes, color: Colors.blue),
                              alignLabelWithHint: true,
                            ),
                            maxLines: 4,
                            maxLength: 1000,
                          ),
                        ),
                      ),
                      SizedBox(height: 16),

                      // Seletor de Data
                      Card(
                        elevation: 2,
                        child: ListTile(
                          leading: Icon(Icons.calendar_today, color: Colors.blue),
                          title: Text(
                            'Data de Vencimento',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            _dueDate == null
                                ? 'Nenhuma data selecionada'
                                : '${_dueDate!.day.toString().padLeft(2, '0')}/${_dueDate!.month.toString().padLeft(2, '0')}/${_dueDate!.year}',
                            style: TextStyle(
                              color: _dueDate == null ? Colors.grey : Colors.black87,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_dueDate != null)
                                IconButton(
                                  icon: Icon(Icons.clear, color: Colors.red),
                                  onPressed: _clearDate,
                                  tooltip: 'Limpar data',
                                ),
                              Icon(Icons.arrow_drop_down),
                            ],
                          ),
                          onTap: _selectDueDate,
                        ),
                      ),
                      SizedBox(height: 16),

                      // Seletor de Prioridade
                      Card(
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.priority_high, color: Colors.blue),
                                  SizedBox(width: 8),
                                  Text(
                                    'Prioridade *',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 12),
                              DropdownButtonFormField<int>(
                                value: _prioridade,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 1,
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: Colors.blue,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Text('Muito Baixa'),
                                      ],
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 2,
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: Colors.cyan,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Text('Baixa'),
                                      ],
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 3,
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: Colors.yellow.shade700,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Text('Média'),
                                      ],
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 4,
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: Colors.orange,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Text('Alta'),
                                      ],
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 5,
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: Colors.red,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Text('Muito Alta'),
                                      ],
                                    ),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    _prioridade = value!;
                                  });
                                },
                                validator: (value) {
                                  if (value == null || value < 1 || value > 5) {
                                    return 'Selecione uma prioridade válida';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 16),

                      // Preview da Prioridade
                      Card(
                        elevation: 2,
                        color: _getPrioridadeColor(_prioridade).withOpacity(0.1),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _getPrioridadeColor(_prioridade).withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.info_outline,
                                  color: _getPrioridadeColor(_prioridade),
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Prioridade Selecionada',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    Text(
                                      _getPrioridadeText(_prioridade),
                                      style: TextStyle(
                                        color: _getPrioridadeColor(_prioridade),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // Botão de Salvar fixo na parte inferior
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.3),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: (!_userDataLoaded || _isLoading) ? null : _saveTask,
                icon: _isLoading
                    ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                    : Icon(Icons.save, color: Colors.white),
                label: Text(
                  _isLoading
                      ? (widget.isEditing ? 'Salvando...' : 'Criando...')
                      : (widget.isEditing ? 'SALVAR ALTERAÇÕES' : 'CRIAR TAREFA'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  disabledBackgroundColor: Colors.grey[400],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getPrioridadeColor(int prioridade) {
    switch (prioridade) {
      case 1: return Colors.blue;
      case 2: return Colors.cyan;
      case 3: return Colors.yellow.shade700;
      case 4: return Colors.orange;
      case 5: return Colors.red;
      default: return Colors.blue;
    }
  }
}