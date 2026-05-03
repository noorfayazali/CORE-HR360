import 'package:flutter/material.dart';

/// Modern Radio Group implementation without deprecated properties
class ModernRadioGroup<T> extends StatelessWidget {
  final T value;
  final Widget title;
  final Widget? subtitle;
  final bool enabled;

  const ModernRadioGroup({
    super.key,
    required this.value,
    required this.title,
    this.subtitle,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return RadioListTile<T>(
      value: value,
      title: title,
      subtitle: subtitle,
      enabled: enabled,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
    );
  }
}

/// Modern Radio Group Field using FormField for validation and state management
class ModernRadioGroupField<T> extends FormField<T> {
  ModernRadioGroupField({
    super.key,
    required List<T> values,
    required List<Widget> titles,
    List<Widget?>? subtitles,
    super.initialValue,
    super.onSaved,
    super.validator,
    super.enabled = true,
    ValueChanged<T?>? onChanged,
  }) : super(
          builder: (FormFieldState<T> field) {
            return RadioGroup<T>(
              groupValue: field.value,
              onChanged: enabled ? (T? newValue) {
                field.didChange(newValue);
                onChanged?.call(newValue);
              } : (T? value) {},
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < values.length; i++)
                    ModernRadioGroup<T>(
                      value: values[i],
                      title: titles[i],
                      subtitle: subtitles?[i],
                      enabled: enabled,
                    ),
                  if (field.hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0, left: 16.0),
                      child: Text(
                        field.errorText!,
                        style: TextStyle(
                          color: Theme.of(field.context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
}

/// Simple Radio Group component for basic radio button groups
class SimpleRadioGroup<T> extends StatefulWidget {
  final T? groupValue;
  final List<T> values;
  final List<Widget> labels;
  final ValueChanged<T?>? onChanged;
  final bool enabled;

  const SimpleRadioGroup({
    super.key,
    this.groupValue,
    required this.values,
    required this.labels,
    this.onChanged,
    this.enabled = true,
  });

  @override
  State<SimpleRadioGroup<T>> createState() => _SimpleRadioGroupState<T>();
}

class _SimpleRadioGroupState<T> extends State<SimpleRadioGroup<T>> {
  T? _selectedValue;

  @override
  void initState() {
    super.initState();
    _selectedValue = widget.groupValue;
  }

  @override
  void didUpdateWidget(covariant SimpleRadioGroup<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.groupValue != oldWidget.groupValue) {
      _selectedValue = widget.groupValue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return RadioGroup<T>(
      groupValue: _selectedValue,
      onChanged: widget.enabled ? (T? value) {
        setState(() {
          _selectedValue = value;
        });
        widget.onChanged?.call(value);
      } : (T? value) {},
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < widget.values.length; i++)
            ModernRadioGroup<T>(
              value: widget.values[i],
              title: widget.labels[i],
              enabled: widget.enabled,
            ),
        ],
      ),
    );
  }
}
