import 'package:email_validator/email_validator.dart';

/// Validadores de entrada
/// 
/// ⚠️ SEGURIDAD: 
/// - Validar TODOS los inputs del usuario
/// - Prevenir inyección de código/HTML
/// - Sanitizar antes de enviar al backend
class Validators {
  /// Valida email
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'El email es requerido';
    }
    
    if (!EmailValidator.validate(value)) {
      return 'Email inválido';
    }
    
    return null;
  }

  /// Valida contraseña
  /// 
  /// Requisitos de seguridad:
  /// - Mínimo 8 caracteres
  /// - Al menos una mayúscula
  /// - Al menos una minúscula
  /// - Al menos un número
  /// - Al menos un carácter especial
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es requerida';
    }
    
    if (value.length < 8) {
      return 'La contraseña debe tener al menos 8 caracteres';
    }
    
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'La contraseña debe contener al menos una mayúscula';
    }
    
    if (!value.contains(RegExp(r'[a-z]'))) {
      return 'La contraseña debe contener al menos una minúscula';
    }
    
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'La contraseña debe contener al menos un número';
    }
    
    if (!value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      return 'La contraseña debe contener al menos un carácter especial';
    }
    
    return null;
  }

  /// Valida que dos contraseñas coincidan
  static String? validatePasswordMatch(String? value, String? otherValue) {
    if (value == null || value.isEmpty) {
      return 'Confirme la contraseña';
    }
    
    if (value != otherValue) {
      return 'Las contraseñas no coinciden';
    }
    
    return null;
  }

  /// Valida que un campo no esté vacío
  static String? validateRequired(String? value, {String fieldName = 'Este campo'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es requerido';
    }
    return null;
  }

  /// Valida longitud mínima
  static String? validateMinLength(String? value, int minLength, {String fieldName = 'Este campo'}) {
    if (value == null || value.length < minLength) {
      return '$fieldName debe tener al menos $minLength caracteres';
    }
    return null;
  }

  /// Valida longitud máxima
  static String? validateMaxLength(String? value, int maxLength, {String fieldName = 'Este campo'}) {
    if (value != null && value.length > maxLength) {
      return '$fieldName no puede tener más de $maxLength caracteres';
    }
    return null;
  }

  /// Sanitiza entrada de texto para prevenir inyección
  /// 
  /// ⚠️ SEGURIDAD: Remueve caracteres peligrosos
  static String sanitizeInput(String input) {
    // Remover caracteres de control y scripts
    return input
        .replaceAll(RegExp(r'<script[^>]*>.*?</script>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll(RegExp(r'[^\w\s\-.,!?@#$%&*()]'), '')
        .trim();
  }

  /// Valida número de teléfono (formato boliviano)
  static String? validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Opcional
    }
    
    // Formato: 7XXXXXXXX o +5917XXXXXXXX
    final phoneRegex = RegExp(r'^(\+591)?[67]\d{7}$');
    if (!phoneRegex.hasMatch(value.replaceAll(RegExp(r'[\s\-]'), ''))) {
      return 'Número de teléfono inválido';
    }
    
    return null;
  }
}
