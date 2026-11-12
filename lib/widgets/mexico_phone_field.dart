//* Campo de teléfono México: prefijo +52 visible y máximo 10 dígitos.
//? Dependencias: flutter/material, Validators.mexicoPhone.
//! Validación estricta de 10 dígitos antes de login, registro o SMS.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/validators.dart';

//* Campo de teléfono mexicano: prefijo +52 fijo y máximo 10 dígitos.
class MexicoPhoneField extends StatelessWidget {
  const MexicoPhoneField({
    super.key,
    required this.controller,
    this.validator,
  });

  final TextEditingController controller;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Teléfono con lada de México más 52',
      child: TextFormField(
        controller: controller,
        validator: validator ?? Validators.mexicoPhone,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        style: const TextStyle(fontSize: 20),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(10),
        ],
        decoration: const InputDecoration(
          labelText: 'Teléfono',
          hintText: 'Ej: 5512345678',
          prefixIcon: Padding(
            padding: EdgeInsets.only(left: 12, right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.phone, size: 28),
                SizedBox(width: 8),
                Text(
                  '+52',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          prefixIconConstraints: BoxConstraints(minWidth: 0, minHeight: 0),
        ),
      ),
    );
  }
}
