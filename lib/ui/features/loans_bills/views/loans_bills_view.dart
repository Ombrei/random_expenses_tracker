import 'package:material_ui/material_ui.dart';

import 'bills_tab.dart';
import 'loans_tab.dart';

/// Unified 2-tab hub for Philippine Loans Tracker and Monthly Bills Tracker.
class LoansBillsView extends StatelessWidget {
  const LoansBillsView({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialTabIndex.clamp(0, 1),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Loans & Bills'),
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(
                icon: Icon(Icons.request_quote_outlined, size: 18),
                text: 'Loans',
              ),
              Tab(
                icon: Icon(Icons.receipt_long_outlined, size: 18),
                text: 'Bills',
              ),
            ],
          ),
        ),
        body: const TabBarView(children: <Widget>[LoansTab(), BillsTab()]),
      ),
    );
  }
}
