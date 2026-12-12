import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';

class ChannelSearchBar extends StatefulWidget {
  const ChannelSearchBar({
    super.key,
    required this.focusNode,
    required this.initialQuery,
    required this.onQueryChanged,
  });

  final FocusNode focusNode;
  final String initialQuery;
  final ValueChanged<String> onQueryChanged;

  @override
  State<ChannelSearchBar> createState() => _ChannelSearchBarState();
}

class _ChannelSearchBarState extends State<ChannelSearchBar> {
  late final TextEditingController _controller;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void didUpdateWidget(covariant ChannelSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery.isEmpty && _controller.text.isNotEmpty) {
      _controller.clear();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(Motion.standard, () {
      widget.onQueryChanged(value);
    });
    setState(() {});
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    widget.onQueryChanged('');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return SizedBox(
      height: 44,
      child: TextField(
        controller: _controller,
        focusNode: widget.focusNode,
        onChanged: _onChanged,
        textInputAction: TextInputAction.search,
        style: t.bodyMedium,
        decoration: InputDecoration(
          hintText: AppStrings.searchPlaceholder,
          hintStyle: t.bodyMedium?.copyWith(color: s.onSurfaceVariant),
          filled: true,
          fillColor: s.surfaceContainerHigh,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: Spacing.md,
            vertical: Spacing.md,
          ),
          prefixIcon: Icon(Icons.search, size: 20, color: s.onSurfaceVariant),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  tooltip: AppStrings.clearSearch,
                  onPressed: _clear,
                  icon: Icon(Icons.close, size: 18, color: s.onSurfaceVariant),
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.search),
            borderSide: BorderSide(color: s.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.search),
            borderSide: BorderSide(color: s.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.search),
            borderSide: BorderSide(color: s.primary, width: 2),
          ),
        ),
      ),
    );
  }
}
