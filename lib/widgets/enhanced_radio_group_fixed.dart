import 'package:flutter/material.dart';

/// Enhanced Radio Group widget using the modern RadioGroup approach
class EnhancedRadioGroup<T> extends StatelessWidget {
  final T value;
  final Widget title;
  final Widget? subtitle;
  final bool enabled;

  const EnhancedRadioGroup({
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

/// Modern Radio Group Field using RadioGroup ancestor
class RadioGroupField<T> extends FormField<T> {
  RadioGroupField({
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
              } : (T? _) {},
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < values.length; i++)
                    RadioListTile<T>(
                      value: values[i],
                      title: titles[i],
                      subtitle: subtitles?[i],
                      enabled: enabled,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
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
