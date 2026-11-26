// lib/core/widgets/deferred_route_loader.dart
// Widget bọc tải lười (Deferred Loading) cho các phân hệ Seller & Admin trên Flutter Web.
// Giúp tách riêng mã nguồn quản trị khỏi bundle `main.dart.js` ban đầu của khách hàng.

import 'package:flutter/material.dart';

import '../theme.dart';

class DeferredRouteLoader extends StatefulWidget {
  const DeferredRouteLoader({
    super.key,
    required this.libraryKey,
    required this.loadLibrary,
    required this.builder,
    this.loadingLabel = 'Đang tải phân hệ...',
  });

  final String libraryKey;
  final Future<void> Function() loadLibrary;
  final Widget Function() builder;
  final String loadingLabel;

  /// Bộ nhớ đệm các thư viện đã nạp trong phiên hiện tại để không hiện loading lặp lại.
  static final Set<String> _loadedKeys = <String>{};

  @override
  State<DeferredRouteLoader> createState() => _DeferredRouteLoaderState();
}

class _DeferredRouteLoaderState extends State<DeferredRouteLoader> {
  late bool _isLoaded;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _isLoaded = DeferredRouteLoader._loadedKeys.contains(widget.libraryKey);
    if (!_isLoaded) {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      await widget.loadLibrary();
      DeferredRouteLoader._loadedKeys.add(widget.libraryKey);
      if (mounted) {
        setState(() {
          _isLoaded = true;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoaded) {
      return widget.builder();
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 42,
                  color: AppColors.crimson,
                ),
                const SizedBox(height: 12),
                Text(
                  'Không thể tải phân hệ: $_error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _error = null);
                    _load();
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Thử lại'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: AppColors.navyPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.loadingLabel,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
