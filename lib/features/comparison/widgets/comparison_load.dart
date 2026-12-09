import 'package:flutter/material.dart';
import '../services/comparison_api.dart';

/// A new key identifies a new lineup, record, or account. Late responses
/// belong to the previous widget and cannot populate the new screen.
class ComparisonLoad<T> extends StatefulWidget {
  const ComparisonLoad({
    super.key,
    required this.load,
    required this.builder,
    this.frame,
  });
  final Widget Function(Widget)? frame;
  final Future<T> Function() load;
  final Widget Function(T) builder;
  @override
  State<ComparisonLoad<T>> createState() => _ComparisonLoadState<T>();
}

class _ComparisonLoadState<T> extends State<ComparisonLoad<T>> {
  Widget frame(Widget child) => widget.frame?.call(child) ?? child;
  // Keep the same request across rebuilds until the user retries or the lineup key changes.
  late Future<T> result = widget.load();
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: result,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return frame(const Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        final error = snapshot.error;
        return frame(
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  error is ComparisonFailure
                      ? error.message
                      : 'Could not load comparison data.',
                ),
                TextButton(
                  onPressed: () {
                    final retry = widget.load();
                    setState(() {
                      result = retry;
                    });
                  },
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        );
      }
      return widget.builder(snapshot.requireData);
    },
  );
}
