import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class Task {
  final int id;
  final String titulo;
  final String observacoes;
  final int prioridade;
  final bool concluido;
  final String? dueDate;
  final String? dataConclusao;
  final int userId;

  Task({
    required this.id,
    required this.titulo,
    required this.observacoes,
    required this.prioridade,
    required this.concluido,
    this.dueDate,
    this.dataConclusao,
    required this.userId,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] ?? 0,
      titulo: json['titulo'] ?? '',
      observacoes: json['observacoes'] ?? '',
      prioridade: json['prioridade'] ?? 1,
      concluido: json['concluido'] ?? false,
      dueDate: json['due_date'],
      dataConclusao: json['data_conclusao'],
      userId: json['user_id'] ?? 0,
    );
  }

  /// Getter que já formata a data
  String get formattedDueDate {
    if (dueDate == null) return 'Sem prazo';
    try {
      final date = DateTime.parse(dueDate!);
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (e) {
      return dueDate!; // fallback se não conseguir converter
    }
  }

  String get prioridadeText {
    switch (prioridade) {
      case 1:
        return 'Muito Baixa';
      case 2:
        return 'Baixa';
      case 3:
        return 'Média';
      case 4:
        return 'Alta';
      case 5:
        return 'Muito Alta';
      default:
        return 'Normal';
    }
  }

  Color get prioridadeColor {
    switch (prioridade) {
      case 1:
        return Colors.blue;
      case 2:
        return Colors.cyan;
      case 3:
        return Colors.yellow;
      case 4:
        return Colors.orange;
      case 5:
        return Colors.red;
      default:
        return Colors.blue;
    }
  }
}
