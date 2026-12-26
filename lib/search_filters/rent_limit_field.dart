import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../formatters.dart';
import '../listing_form/rent_parser.dart';

/// How the student types the maximum rent: full UZS or millions of UZS.
enum _RentUnit { uzs, millions }

/// A maximum-rent input with a UZS / Millions unit menu. It reports the limit
/// in full UZS (or null for no limit), which is what the Explore rent filter
/// stores, so it can edit that state without a second rent model.
///
/// Null alone can not tell "no limit" from "not a valid amount", so validity is
/// reported separately. Do not save the limit while the input is invalid.
class RentLimitField extends StatefulWidget {
  const RentLimitField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onValidityChanged,
  });

  /// The current limit in UZS, or null for no limit.
  final int? value;

  /// Called with the limit in UZS, or null when the field is empty or invalid.
  final ValueChanged<int?> onChanged;

  /// Called when the input becomes invalid (false) or valid again (true). An
  /// empty field is valid. The field starts valid.
  final ValueChanged<bool> onValidityChanged;

  @override
  State<RentLimitField> createState() => _RentLimitFieldState();
}

class _RentLimitFieldState extends State<RentLimitField>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value == null ? '' : _rentText(widget.value!, _RentUnit.uzs),
  );
  late int? _rent = widget.value;
  _RentUnit _unit = _RentUnit.uzs;
  bool _invalid = false;

  /// Keeps an invalid input (and its error) when a list scrolls it away.
  @override
  bool get wantKeepAlive => true;

  @override
  void didUpdateWidget(RentLimitField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The parent changed the limit (for example "Clear filters").
    if (widget.value != _rent) {
      _rent = widget.value;
      _invalid = false;
      _controller.text = _rent == null ? '' : _rentText(_rent!, _unit);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? _parse(String value) {
    final text = value.trim();
    if (text.isEmpty) return null;
    final parsed = parseRentUzs(
      _unit == _RentUnit.millions ? '${text}m' : text,
    );
    return parsed != null && parsed > 0 ? parsed : null;
  }

  static String _rentText(int rent, _RentUnit unit) {
    if (unit == _RentUnit.uzs) return rent.toString();
    final whole = rent ~/ 1000000;
    final fraction = (rent % 1000000)
        .toString()
        .padLeft(6, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return fraction.isEmpty ? '$whole' : '$whole.$fraction';
  }

  void _onChanged(String value) {
    final rent = _parse(value);
    final invalid = value.trim().isNotEmpty && rent == null;
    final validityChanged = invalid != _invalid;
    setState(() {
      _rent = rent;
      _invalid = invalid;
    });
    widget.onChanged(rent);
    if (validityChanged) widget.onValidityChanged(!invalid);
  }

  void _changeUnit(_RentUnit unit) {
    if (unit == _unit) return;
    final wasInvalid = _invalid;
    setState(() {
      _unit = unit;
      _invalid = false;
      _controller.text = _rent == null ? '' : _rentText(_rent!, unit);
    });
    // An invalid amount can not be converted, so the field is now empty.
    if (wasInvalid) widget.onValidityChanged(true);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final inMillions = _unit == _RentUnit.millions;
    final theme = Theme.of(context);

    return TextField(
      key: const Key('rent_limit_field'),
      controller: _controller,
      keyboardType: inMillions
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.number,
      inputFormatters: [
        inMillions
            ? FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
            : FilteringTextInputFormatter.digitsOnly,
      ],
      decoration: InputDecoration(
        labelText: 'Maximum monthly rent',
        hintText: inMillions ? '3.5' : '3500000',
        suffixIcon: PopupMenuButton<_RentUnit>(
          key: const Key('rent_limit_unit'),
          tooltip: 'Rent unit',
          initialValue: _unit,
          onSelected: _changeUnit,
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _RentUnit.uzs,
              child: Text('UZS', key: Key('rent_limit_unit_uzs')),
            ),
            PopupMenuItem(
              value: _RentUnit.millions,
              child: Text('Millions', key: Key('rent_limit_unit_millions')),
            ),
          ],
          child: Padding(
            padding: const EdgeInsets.only(left: 8, right: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  inMillions ? 'Millions' : 'UZS',
                  key: const Key('rent_limit_unit_label'),
                  style: theme.textTheme.labelLarge,
                ),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
        helperText: _rent != null
            ? 'Up to ${formatRentUzs(_rent!)}'
            : inMillions
            ? 'Amount in millions of UZS'
            : 'Amount in UZS',
        helperMaxLines: 2,
        errorText: _invalid
            ? (inMillions
                  ? 'Enter millions above 0, for example 3.5.'
                  : 'Enter an amount above 0, for example 3500000.')
            : null,
        errorMaxLines: 2,
      ),
      onChanged: _onChanged,
    );
  }
}
