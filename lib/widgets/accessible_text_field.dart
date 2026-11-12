//* Campo de texto reutilizable con etiqueta clara y tamaño accesible.
//? Dependencias: flutter/material, flutter/services.
//* Usado en formularios de registro, login y verificación.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

//* Campo de texto con etiqueta clara y tamaño accesible.
class AccessibleTextField extends StatelessWidget {
  const AccessibleTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.inputFormatters,
    this.textInputAction,
    this.onSubmitted,
    this.suffixIcon,
    this.readOnly = false,
    this.onTap,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final void Function(String)? onSubmitted;
  final Widget? suffixIcon;
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    //* Semantics mejora lectores de pantalla para adultos mayores.
    return Semantics(
      label: label,
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        obscureText: obscureText,
        maxLines: maxLines,
        inputFormatters: inputFormatters,
        textInputAction: textInputAction,
        onFieldSubmitted: onSubmitted,
        readOnly: readOnly,
        onTap: onTap,
        style: const TextStyle(fontSize: 20),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }
}
