import 'package:flutter/material.dart';
import '../../modules/models/hardware_module.dart';


class ModuleLinkDialog {
  static Future<HardwareModule?> show(BuildContext context, List<HardwareModule> modules) {
    return showDialog<HardwareModule>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('¿Vincular a un módulo?'),
        children: [
          for (final m in modules)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, m),
              child: ListTile(
                leading: const Icon(Icons.memory),
                title: Text(m.name),
                subtitle: Text('Variables: ${m.variables.values.join(', ')}'),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Sin módulo (configurar a mano)'),
          ),
        ],
      ),
    );
  }
}
