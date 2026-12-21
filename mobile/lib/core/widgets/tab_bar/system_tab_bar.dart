import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_tab_bar.dart';
import 'tab_bar_colors.dart';
import 'tab_icon_raster.dart';
import 'tab_item.dart';

typedef TabIconLoader = Future<Uint8List> Function(IconData icon);

final _rasterized = <IconData, Future<Uint8List>>{};

Future<Uint8List> _rasterize(IconData icon) => _rasterized.putIfAbsent(
  icon,
  () => TabIconRaster.png(icon, size: 25, scale: 3)
    ..catchError((Object _) {
      _rasterized.remove(icon);
      return Uint8List(0);
    }),
);

class const SystemTabBar({
  super.key,
  required final List<TabItem> items,
  required final int index,
  required final ValueChanged<int> onChanged,
  final TabIconLoader iconLoader = _rasterize,
}) extends StatefulWidget {
  static const double height = 96;
  static const String viewType = 'eguard/native_tab_bar';

  static bool get isSupported {
    if (kIsWeb || !Platform.isIOS) return false;
    final major = RegExp(r'\d+').firstMatch(Platform.operatingSystemVersion);
    return major != null && int.parse(major.group(0)!) >= 26;
  }

  @override
  State<SystemTabBar> createState() => _SystemTabBarState();
}

class _SystemTabBarState() extends State<SystemTabBar> {
  List<Uint8List>? _icons;
  List<Uint8List>? _activeIcons;
  bool _failed = false;
  MethodChannel? _channel;
  Object? _sent;
  int? _nativeIndex;

  @override
  void initState() {
    super.initState();
    _loadIcons();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SystemTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final refs = widget.items.map((i) => (i.icon, i.activeIcon)).toList();
    final oldRefs = oldWidget.items.map((i) => (i.icon, i.activeIcon)).toList();
    if (!listEquals(refs, oldRefs)) {
      _loadIcons();
      return;
    }
    _sync();
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> _loadIcons() async {
    final items = widget.items;
    try {
      final icons = await Future.wait(
        items.map((i) => widget.iconLoader(i.icon)),
      );
      final active = await Future.wait(
        items.map((i) => widget.iconLoader(i.activeIcon)),
      );
      if (!mounted || !identical(items, widget.items)) return;
      setState(() {
        _icons = icons;
        _activeIcons = active;
      });
      _sync();
    } on Exception catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'system_tab_bar',
          context: ErrorDescription('en préparant les icônes de la barre iOS'),
        ),
      );
      if (mounted) setState(() => _failed = true);
    }
  }

  Map<String, Object?> _params() {
    final palette = TabBarColors.of(context);
    return {
      'labels': [for (final item in widget.items) item.label],
      'icons': _icons,
      'activeIcons': _activeIcons,
      'selectedColor': palette.primaryInk.toARGB32(),
      'unselectedColor': palette.ink.toARGB32(),
      'dark': Theme.of(context).brightness == Brightness.dark,
    };
  }

  Object _signature(Map<String, Object?> params) => Object.hashAll([
    ...params['labels']! as List,
    params['selectedColor'],
    params['unselectedColor'],
    params['dark'],
    identityHashCode(_icons),
  ]);

  void _sync() {
    final channel = _channel;
    if (channel == null || _icons == null) return;
    final params = _params();
    final signature = _signature(params);
    final indexStale = widget.index != _nativeIndex;
    if (signature == _sent && !indexStale) return;
    _sent = signature;
    if (indexStale) {
      params['index'] = widget.index;
      _nativeIndex = widget.index;
    }
    unawaited(channel.invokeMethod<void>('update', params));
  }

  Future<void> _onNative(MethodCall call) async {
    if (call.method != 'selected') return;
    final index = (call.arguments as Map<Object?, Object?>)['index'];
    if (index is! int || index < 0 || index >= widget.items.length) return;
    _nativeIndex = index;
    if (index == widget.index) return;
    widget.onChanged(index);
  }

  void _created(int id) {
    final channel = MethodChannel('${SystemTabBar.viewType}_$id');
    channel.setMethodCallHandler(_onNative);
    _channel = channel;
    _sent = _signature(_params());
    _nativeIndex = widget.index;
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(15, 0, 15, GlassTabBar.bottomGap),
        child: GlassTabBar(
          items: widget.items,
          index: widget.index,
          onChanged: widget.onChanged,
        ),
      );
    }
    if (_icons == null) return const SizedBox(height: SystemTabBar.height);

    return SizedBox(
      height: SystemTabBar.height,
      child: UiKitView(
        viewType: SystemTabBar.viewType,
        creationParams: {..._params(), 'index': widget.index},
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _created,
        gestureRecognizers: const {
          Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
        },
      ),
    );
  }
}
