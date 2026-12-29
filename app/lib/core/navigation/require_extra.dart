import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

GoRouterRedirect requireExtra<T>(String fallback) =>
    (BuildContext context, GoRouterState state) =>
        state.extra is T ? null : fallback;
