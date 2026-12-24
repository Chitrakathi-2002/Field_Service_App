import 'package:flutter/material.dart';

/// Waiting for a page or a part of it: a spinner in the middle of the space there is.
class FsLoader extends StatelessWidget {
  const FsLoader({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

/// A small spinner in place of a button's text while its request runs.
class FsButtonLoader extends StatelessWidget {
  final double size;
  final Color? color;

  const FsButtonLoader({super.key, this.size = 18, this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: size,
    width: size,
    child: CircularProgressIndicator(strokeWidth: 2, color: color),
  );
}
