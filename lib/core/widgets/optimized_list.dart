import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OptimizedListView<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(BuildContext, T, int) itemBuilder;
  final Widget? loadingWidget;
  final Widget? emptyWidget;
  final Widget? errorWidget;
  final bool hasMore;
  final Future<void> Function() onLoadMore;
  final ScrollController? scrollController;
  final EdgeInsets padding;
  final bool shrinkWrap;
  final Axis scrollDirection;

  const OptimizedListView({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.loadingWidget,
    this.emptyWidget,
    this.errorWidget,
    this.hasMore = false,
    required this.onLoadMore,
    this.scrollController,
    this.padding = EdgeInsets.zero,
    this.shrinkWrap = false,
    this.scrollDirection = Axis.vertical,
  });

  @override
  State<OptimizedListView<T>> createState() => _OptimizedListViewState<T>();
}

class _OptimizedListViewState<T> extends State<OptimizedListView<T>> {
  late ScrollController _scrollController;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController = widget.scrollController ?? ScrollController();
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels ==
            _scrollController.position.maxScrollExtent &&
        widget.hasMore &&
        !_isLoadingMore) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;
    
    setState(() {
      _isLoadingMore = true;
    });
    
    try {
      await widget.onLoadMore();
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return widget.emptyWidget ??
          const Center(
            child: Text('No items found'),
          );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: widget.padding,
      shrinkWrap: widget.shrinkWrap,
      scrollDirection: widget.scrollDirection,
      itemCount: widget.items.length + (widget.hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == widget.items.length) {
          return widget.loadingWidget ??
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              );
        }
        
        final item = widget.items[index];
        return widget.itemBuilder(context, item, index);
      },
    );
  }
}

// Simple version without complex provider dependencies
class LazyLoadBuilder<T> extends ConsumerWidget {
  final Future<List<T>> data;
  final Widget Function(List<T> items) loadedBuilder;
  final Widget Function()? loadingBuilder;
  final Widget Function(String error)? errorBuilder;

  const LazyLoadBuilder({
    super.key,
    required this.data,
    required this.loadedBuilder,
    this.loadingBuilder,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncValue = ref.watch(FutureProvider((ref) => data));

    return asyncValue.when(
      data: (items) => loadedBuilder(items),
      loading: () => loadingBuilder?.call() ??
          const Center(child: CircularProgressIndicator()),
      error: (error, stack) => errorBuilder?.call(error.toString()) ??
          Center(
            child: Text('Error: $error'),
          ),
    );
  }
}