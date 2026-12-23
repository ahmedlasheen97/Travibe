import 'dart:async';

import 'package:flutter/widgets.dart';
import '../data/call_models.dart';

/// Rebuilds every second with the time since [since], e.g. `02:41`.
class CallTimer extends StatefulWidget {
  const CallTimer({super.key, required this.since, required this.builder});
  final DateTime since;
  final Widget Function(BuildContext context, String elapsed) builder;
  @override
  State<CallTimer> createState() => _CallTimerState();
}

class _CallTimerState extends State<CallTimer> {
  late final Timer _tick = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );
  @override
  void initState() {
    super.initState();
    _tick;
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    formatCallDuration(DateTime.now().difference(widget.since)),
  );
}
