import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/responsive.dart';
import 'detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  Timer? _debounce;
  int _requestId = 0;
  String _query = '';
  bool _searching = false;
  List<MediaItem>? _results;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _query = value.trim();
    _debounce?.cancel();
    if (_query.isEmpty) {
      _requestId++;
      setState(() {
        _results = null;
        _searching = false;
      });
      return;
    }
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 320), () => _run(_query));
  }

  Future<void> _run(String query) async {
    final id = ++_requestId;
    setState(() => _searching = true);
    List<MediaItem> results = const [];
    try {
      results = await context.read<AppState>().search(query);
    } catch (_) {
      results = const [];
    }
    if (!mounted || id != _requestId) return;
    setState(() {
      _results = results;
      _searching = false;
    });
  }

  void _clear() {
    _controller.clear();
    _debounce?.cancel();
    _requestId++;
    _query = '';
    setState(() {
      _results = null;
      _searching = false;
    });
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onDark: false,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      onChanged: _onChanged,
                      onSubmitted: (v) {
                        final q = v.trim();
                        if (q.isNotEmpty) {
                          _query = q;
                          _run(q);
                        }
                      },
                      textInputAction: TextInputAction.search,
                      style: TextStyle(fontSize: 14.5, color: VelaColors.text),
                      decoration: InputDecoration(
                        hintText: 'Search movies, series…',
                        prefixIcon: Icon(Icons.search_rounded, size: 20, color: VelaColors.faint),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: Icon(Icons.close_rounded, size: 18, color: VelaColors.muted),
                                onPressed: _clear,
                                tooltip: 'Clear',
                              ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_searching) const LinearProgressIndicator(minHeight: 1.5),
            Expanded(child: _buildBody(state)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(AppState state) {
    if (_query.isEmpty) {
      return const Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.search_rounded,
            title: 'Search your sources',
            message: 'Look through the catalogs your addons provide, plus titles already in your library.',
            compact: true,
          ),
        ),
      );
    }
    final results = _results;
    if (results == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4)),
            SizedBox(height: 14),
            Text('Searching your addons…', style: TextStyle(fontSize: 13, color: VelaColors.muted)),
          ],
        ),
      );
    }
    if (results.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No matches',
            message: state.hasSearchableCatalog
                ? 'Nothing matched "$_query" in your sources.'
                : 'Nothing in your loaded catalogs or library matched "$_query". Add an addon with search support for online search.',
            compact: true,
          ),
        ),
      );
    }
    // 3 poster columns on phones, more on tablets / wide windows, centered.
    return ReadableWidth(
      maxWidth: VelaLayout.maxContentWidth,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const horizontalPadding = 44.0;
          const spacing = 10.0;
          final available = constraints.maxWidth - horizontalPadding;
          final columns = VelaLayout.posterColumns(available, spacing: spacing);
          final cardWidth = (available - spacing * (columns - 1)) / columns;
          final cardHeight = cardWidth * 158 / 112;
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 14,
              crossAxisSpacing: spacing,
              childAspectRatio: cardWidth / cardHeight,
            ),
            itemCount: results.length,
            itemBuilder: (context, index) {
              final item = results[index];
              return PosterCard(
                item: item,
                width: cardWidth,
                height: cardHeight,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => DetailScreen(item: item)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
