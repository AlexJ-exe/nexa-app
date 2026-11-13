import 'package:flutter/material.dart';
import '../../../core/widgets/widget_contract.dart';

class SerialTerminalWidget implements DashboardWidgetContract {
  @override
  final String id;
  @override
  final String type = 'serial_terminal';
  @override
  final String title;
  @override
  final WidgetPosition position;
  @override
  final Map<String, String> bindings;
  @override
  final Map<String, dynamic> config;

  final Function(String command)? onSendCommand;
  final VoidCallback? onClearLogs;

  SerialTerminalWidget({
    required this.id,
    required this.title,
    required this.position,
    required this.bindings,
    required this.config,
    this.onSendCommand,
    this.onClearLogs,
  });

  @override
  Widget buildWidget(BuildContext context, Map<String, dynamic> currentVariables) {
    final String rxKey = bindings['rx'] ?? 'serial_rx';
    final bool autoScroll = config['auto_scroll'] as bool? ?? true;
    final dynamic rawData = currentVariables[rxKey];


    final List<String> lines = rawData is List
        ? rawData.map((e) => e.toString()).toList()
        : (rawData is String && rawData.isNotEmpty)
        ? rawData.split('\n')
        : const [];

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: _SerialTerminalBody(
          title: title,
          lines: lines,
          autoScroll: autoScroll,
          onSendCommand: onSendCommand,
          onClearLogs: onClearLogs,
        ),
      ),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'title': title,
    'position': position.toJson(),
    'bindings': bindings,
    'config': config,
  };
}

class _SerialTerminalBody extends StatefulWidget {
  final String title;
  final List<String> lines;
  final bool autoScroll;
  final Function(String command)? onSendCommand;
  final VoidCallback? onClearLogs;

  const _SerialTerminalBody({
    required this.title,
    required this.lines,
    required this.autoScroll,
    this.onSendCommand,
    this.onClearLogs,
  });

  @override
  State<_SerialTerminalBody> createState() => _SerialTerminalBodyState();
}

class _SerialTerminalBodyState extends State<_SerialTerminalBody> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant _SerialTerminalBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoScroll && widget.lines.length != oldWidget.lines.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    }
  }

  void _handleSend() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    widget.onSendCommand?.call(text);
    _inputController.clear();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            if (widget.onClearLogs != null)
              InkWell(
                onTap: widget.onClearLogs,
                child: const Icon(Icons.delete_sweep, size: 18),
              ),
          ],
        ),
        const SizedBox(height: 8),


        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1013),
              borderRadius: BorderRadius.circular(6),
            ),
            child: widget.lines.isEmpty
                ? const Text(
              '> Esperando datos...',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: Colors.white38,
              ),
            )
                : ListView.builder(
              controller: _scrollController,
              itemCount: widget.lines.length,
              itemBuilder: (context, index) {
                return Text(
                  widget.lines[index],
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: Colors.greenAccent,
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),


        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _inputController,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Enviar comando...',
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _handleSend(),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              icon: const Icon(Icons.send, size: 18),
              onPressed: _handleSend,
            ),
          ],
        ),
      ],
    );
  }
}