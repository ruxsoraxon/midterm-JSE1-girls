import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum ResultsView { list, map }

/// The List / Map choice at the top of the results. The list and the map are
/// two routes over the same results, and both show this toggle in the same
/// place, so the map reads as another view and not as a sorting option.
class ResultsViewToggle extends StatelessWidget {
  const ResultsViewToggle({super.key, required this.selected});

  /// The view this toggle is shown on.
  final ResultsView selected;

  void _show(BuildContext context, ResultsView view) {
    if (view == ResultsView.map) {
      context.pushNamed('map-results');
    } else if (context.canPop()) {
      // The map is opened on top of the list, so going back shows the list.
      context.pop();
    } else {
      // The map was opened directly by its URL.
      context.goNamed('search-results');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: SegmentedButton<ResultsView>(
        expandedInsets: EdgeInsets.zero,
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(
            value: ResultsView.list,
            icon: Icon(Icons.view_list_outlined),
            label: Text('List', key: Key('results_view_list')),
          ),
          ButtonSegment(
            value: ResultsView.map,
            icon: Icon(Icons.map_outlined),
            label: Text('Map', key: Key('results_view_map')),
          ),
        ],
        selected: {selected},
        onSelectionChanged: (views) => _show(context, views.single),
      ),
    );
  }
}
