import 'package:flutter/material.dart';
import '../models/hardware_module.dart';

/// Diálogo para crear/editar un módulo y TODAS sus propiedades.
/// Los campos se generan a partir de `variables` y `params`, igual que hace
/// `WidgetConfigDialog` con los widgets: bool -> switch, número -> teclado
/// numérico, texto -> texto.
class ModuleFormDialog extends StatefulWidget {
  final HardwareModule? initial;
  const ModuleFormDialog({super.key, this.initial});

  static Future<HardwareModule?> show(BuildContext context, {HardwareModule? initial}) {
    return showDialog<HardwareModule>(
      context: context,
      builder: (_) => ModuleFormDialog(initial: initial),
    );
  }

  @override
  State<ModuleFormDialog> createState() => _ModuleFormDialogState();
}

class _ModuleFormDialogState extends State<ModuleFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late HardwareModule _module;
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    final base = widget.initial ?? HardwareModule.blank(ModuleKind.joystick);
    // Copias: así "Cancelar" no deja modificado el módulo original.
    _module = base.copyWith(
      variables: Map<String, String>.from(base.variables),
      params: Map<String, dynamic>.from(base.params),
    );
    _name = TextEditingController(text: _module.name);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Al cambiar de tipo se cargan las variables/propiedades por defecto de ese tipo.
  void _changeKind(ModuleKind kind) {
    setState(() {
      final blank = HardwareModule.blank(kind);
      // Si el nombre seguía siendo el del tipo anterior, se actualiza también.
      final keepName = _name.text.trim().isNotEmpty && _name.text != _module.kind.label;
      if (!keepName) _name.text = kind.label;
      _module = _module.copyWith(
        kind: kind,
        variables: blank.variables,
        params: blank.params,
      );
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _module.copyWith(name: _name.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.initial == null;
    return AlertDialog(
      title: Text(isNew ? 'Nuevo módulo' : 'Editar módulo'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ModuleKind>(
                initialValue: _module.kind,
                decoration: const InputDecoration(labelText: 'Tipo de módulo'),
                items: [
                  for (final k in ModuleKind.values)
                    DropdownMenuItem(value: k, child: Text(k.label)),
                ],
                // Cambiar el tipo de un módulo ya creado rompería sus widgets.
                onChanged: isNew ? (k) => _changeKind(k ?? _module.kind) : null,
              ),
              const Divider(height: 32),
              const Text('Variables', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              for (final entry in _module.variables.entries)
                Padding(
                  // La key incluye el tipo para que se recreen al cambiar de tipo.
                  key: ValueKey('var-${_module.kind.name}-${entry.key}'),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextFormField(
                    initialValue: entry.value,
                    decoration: InputDecoration(
                      labelText: entry.key,
                      helperText: 'Nombre de variable que usan los widgets',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                    onChanged: (v) => _module.variables[entry.key] = v.trim(),
                  ),
                ),
              const Divider(height: 32),
              const Text('Propiedades', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              for (final entry in _module.params.entries) _paramField(entry),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }

  Widget _paramField(MapEntry<String, dynamic> entry) {
    final value = entry.value;
    if (value is bool) {
      return SwitchListTile(
        key: ValueKey('p-${_module.kind.name}-${entry.key}'),
        contentPadding: EdgeInsets.zero,
        title: Text(entry.key),
        value: value,
        onChanged: (v) => setState(() => _module.params[entry.key] = v),
      );
    }
    return Padding(
      key: ValueKey('p-${_module.kind.name}-${entry.key}'),
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        initialValue: value.toString(),
        decoration: InputDecoration(labelText: entry.key),
        keyboardType: value is num ? TextInputType.number : TextInputType.text,
        onChanged: (v) {
          // Se conserva el tipo original (int / double / texto).
          if (value is int) {
            _module.params[entry.key] = int.tryParse(v) ?? value;
          } else if (value is double) {
            _module.params[entry.key] = double.tryParse(v) ?? value;
          } else {
            _module.params[entry.key] = v;
          }
        },
      ),
    );
  }
}
