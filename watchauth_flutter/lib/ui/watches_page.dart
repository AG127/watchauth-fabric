import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/watches_api.dart';
import '../models/watch_summary.dart';
import 'watch_detail_page.dart';
import 'mint_page.dart';

class WatchesPage extends StatefulWidget {
  const WatchesPage({super.key});

  @override
  State<WatchesPage> createState() => _WatchesPageState();
}

class _WatchesPageState extends State<WatchesPage> {
  final _api = WatchesApi();

  late Future<List<WatchSummary>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.list();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Watches')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final minted = await Navigator.push<WatchSummary>(
            context,
            MaterialPageRoute(builder: (_) => const MintPage()),
          );
          if (minted != null && mounted) {
            setState(() {
              _future = _api.list();
            });
          }
        },
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<WatchSummary>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Failed to load watches.';
            return Center(child: Text(msg));
          }
          final items = snap.data ?? const <WatchSummary>[];
          if (items.isEmpty) {
            return const Center(child: Text('No watches found.'));
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final w = items[i];
              return ListTile(
                title: Text(w.model.isEmpty ? '(no model)' : w.model),
                subtitle: Text('Serial: ${w.serialNo} • Owner: ${w.currentOwner}'),
                trailing: Text(w.supplyChainStatus),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => WatchDetailPage(watch: w)),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

