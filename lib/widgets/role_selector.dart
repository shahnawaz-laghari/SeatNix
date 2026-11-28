import 'package:flutter/material.dart' hide Text;

import '../services/auth_service.dart';
import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';

/// Shared Passenger / Driver switch used by sign-in and sign-up.
class RoleSelector extends StatelessWidget {
  const RoleSelector({super.key, required this.role, required this.onChanged});

  final AccountRole role;
  final ValueChanged<AccountRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: subtleFill(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final option in AccountRole.values)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: () => onChanged(option),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: option == role
                        ? accentColor(context)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        option == AccountRole.driver
                            ? Icons.directions_bus_rounded
                            : Icons.person_outline,
                        size: 17,
                        color: option == role
                            ? buttonTextColor(context)
                            : mutedText(context),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr(
                          option == AccountRole.driver ? 'Driver' : 'Passenger',
                        ),
                        style: TextStyle(
                          color: option == role
                              ? buttonTextColor(context)
                              : mutedText(context),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
