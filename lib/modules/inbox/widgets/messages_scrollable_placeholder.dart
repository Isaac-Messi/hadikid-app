import 'package:flutter/material.dart';

class MessagesScrollablePlaceholder extends StatelessWidget {
  const MessagesScrollablePlaceholder({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
        Center(child: child),
      ],
    );
  }
}
