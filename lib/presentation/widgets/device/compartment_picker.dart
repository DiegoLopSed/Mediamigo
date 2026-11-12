//* Selector visual de casillas A–H (bloquea las ya ocupadas por otro medicamento).
import 'package:flutter/material.dart';

import '../../../core/constants/spacing.dart';
import '../../../core/theme/colors.dart';
import '../../../models/pillbox_compartment.dart';

class CompartmentPicker extends StatelessWidget {
  const CompartmentPicker({
    super.key,
    required this.selectedLetter,
    required this.onSelected,
    this.occupiedBy = const {},
  });

  final String? selectedLetter;
  final ValueChanged<String?> onSelected;

  /// Letra → nombre del medicamento que ya usa esa casilla.
  final Map<String, String> occupiedBy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Casilla del pastillero',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Opcional. Cada casilla solo puede tener un medicamento.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.82,
            children: [
              _NoneTile(
                selected: selectedLetter == null,
                onTap: () => onSelected(null),
              ),
              for (final c in PillboxCompartment.all)
                _LetterTile(
                  compartment: c,
                  selected: selectedLetter == c.letter,
                  occupiedBy: occupiedBy[c.letter],
                  onTap: occupiedBy.containsKey(c.letter)
                      ? null
                      : () => onSelected(c.letter),
                ),
            ],
          ),
          if (selectedLetter != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Seleccionada: ${PillboxCompartment.byLetter(selectedLetter)?.label}',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
          if (occupiedBy.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Las casillas atenuadas ya tienen otro medicamento.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NoneTile extends StatelessWidget {
  const _NoneTile({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.primary.withValues(alpha: 0.12)
          : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 3 : 2,
            ),
          ),
          child: const Text(
            'Ninguna',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _LetterTile extends StatelessWidget {
  const _LetterTile({
    required this.compartment,
    required this.selected,
    required this.onTap,
    this.occupiedBy,
  });

  final PillboxCompartment compartment;
  final bool selected;
  final VoidCallback? onTap;
  final String? occupiedBy;

  @override
  Widget build(BuildContext context) {
    final occupied = occupiedBy != null;
    final fg = compartment.letter == 'A' ||
            compartment.letter == 'F' ||
            compartment.letter == 'G'
        ? Colors.black
        : Colors.white;

    return Opacity(
      opacity: occupied ? 0.45 : 1,
      child: Material(
        color: compartment.color,
        borderRadius: BorderRadius.circular(12),
        elevation: selected ? 4 : 1,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? AppColors.primaryDark
                    : occupied
                        ? AppColors.error
                        : Colors.black26,
                width: selected || occupied ? 3 : 2,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  compartment.letter,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: fg,
                  ),
                ),
                Text(
                  occupied ? 'Ocupada' : compartment.colorName,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (occupied)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      occupiedBy!,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
