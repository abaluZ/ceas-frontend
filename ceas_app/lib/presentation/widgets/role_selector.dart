import 'package:flutter/material.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/theme/app_theme.dart';

/// Selector de rol para demo/testing
///
/// ⚠️ SEGURIDAD: Solo para desarrollo. Remover en producción.
class RoleSelector extends StatelessWidget {
  final AppRole? selectedRole;
  final ValueChanged<AppRole?> onRoleSelected;

  const RoleSelector({
    super.key,
    this.selectedRole,
    required this.onRoleSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CeasColors.gold.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CeasColors.gold.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.science_outlined,
                  size: 16, color: CeasColors.gold),
              const SizedBox(width: 6),
              Text(
                'Modo Demo',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: CeasColors.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<AppRole>(
            value: selectedRole,
            decoration: InputDecoration(
              hintText: 'Selecciona un rol',
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: CeasColors.gold.withOpacity(0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: CeasColors.gold.withOpacity(0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: CeasColors.gold),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            isExpanded: true,
            items: AppRole.values.map((role) {
              return DropdownMenuItem<AppRole>(
                value: role,
                child: Text(
                  role.value.replaceAll('_', ' '),
                  style: const TextStyle(fontSize: 13),
                ),
              );
            }).toList(),
            onChanged: onRoleSelected,
          ),
        ],
      ),
    );
  }
}
