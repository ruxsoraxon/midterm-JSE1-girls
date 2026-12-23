import 'package:flutter/material.dart';

import '../models/listing.dart';

/// The three audience categories as chips. Tapping the selected chip clears it,
/// and with nothing selected every category is shown, so there is no "All"
/// chip. Keys are `<keyPrefix>_<audience name>`.
class AudienceChips extends StatelessWidget {
  const AudienceChips({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.keyPrefix,
  });

  final ListingAudience? selected;
  final ValueChanged<ListingAudience?> onChanged;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in ListingAudience.values)
            ChoiceChip(
              key: Key('${keyPrefix}_${option.name}'),
              label: Text(option.label),
              selected: selected == option,
              onSelected: (isSelected) => onChanged(isSelected ? option : null),
            ),
        ],
      ),
    );
  }
}
