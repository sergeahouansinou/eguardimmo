import 'package:flutter/material.dart';

import 'auth_style.dart';

class const AuthScaffold({
  super.key,
  required final Widget header,
  required final List<Widget> children,
  final Widget? footer,
  final Widget? toast,
  final double topPadding = 16,
  final bool centered = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) spaced.add(const SizedBox(height: 12));
      spaced.add(children[i]);
    }
    return Scaffold(
      backgroundColor: AuthColors.background,
      body: Stack(
        children: [
          Column(
            children: [
              header,
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(24, topPadding, 24, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: centered
                              ? MainAxisAlignment.center
                              : MainAxisAlignment.start,
                          children: [
                            ...spaced,
                            if (footer != null) ...[const Spacer(), footer!],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (toast != null)
            Positioned(left: 16, right: 16, bottom: 92, child: toast!),
        ],
      ),
    );
  }
}
