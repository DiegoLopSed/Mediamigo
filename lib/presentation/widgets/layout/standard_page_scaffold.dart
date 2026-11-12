//* Layout estándar: padding, tipografía y estructura uniforme en pantallas.
import 'package:flutter/material.dart';

import '../../../core/constants/spacing.dart';

class StandardPageScaffold extends StatelessWidget {
  const StandardPageScaffold({
    super.key,
    this.title,
    this.appBarActions,
    this.floatingActionButton,
    this.body,
    this.scrollable = true,
    this.padding = true,
    this.centerBody = false,
  });

  final String? title;
  final List<Widget>? appBarActions;
  final Widget? floatingActionButton;
  final Widget? body;
  final bool scrollable;
  final bool padding;
  final bool centerBody;

  @override
  Widget build(BuildContext context) {
    final content = body ?? const SizedBox.shrink();
    final padded = padding
        ? Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: content,
          )
        : content;

    final bodyWidget = scrollable
        ? SingleChildScrollView(child: padded)
        : centerBody
            ? Center(child: padded)
            : padded;

    return Scaffold(
      appBar: title != null
          ? AppBar(
              title: Text(title!),
              actions: appBarActions,
            )
          : null,
      floatingActionButton: floatingActionButton,
      body: SafeArea(child: bodyWidget),
    );
  }
}
