import 'package:flutter/material.dart';

import 'capture_service.dart';
import 'screens/add.dart';
import 'screens/home.dart';
import 'screens/inbox.dart';
import 'screens/lending.dart';
import 'screens/reports.dart';
import 'screens/voice.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStore.instance.load();
  runApp(const ExpenseApp());
}

class ExpenseApp extends StatelessWidget {
  const ExpenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daily Expense',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _backgroundCapture();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _backgroundCapture();
  }

  Future<void> _backgroundCapture() async {
    try {
      await CaptureService.instance.listen();
      await CaptureService.instance.scanSms(askPermission: false, days: 7);
    } catch (_) {
      // Capture is best-effort; the Inbox screen shows permission problems.
    }
  }

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            onOpenInbox: () => _go(1),
            onOpenLending: () => _go(2),
            onOpenReports: () => _go(3),
          ),
          const InboxScreen(),
          const LendingScreen(),
          const ReportsScreen(),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'voice',
            tooltip: 'Add by voice',
            backgroundColor: C.orange,
            foregroundColor: Colors.white,
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VoiceScreen())),
            child: const Icon(Icons.mic),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'add',
            tooltip: 'Add manually',
            backgroundColor: C.ink,
            foregroundColor: Colors.white,
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddScreen())),
            child: const Icon(Icons.add),
          ),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: store,
        builder: (context, _) => NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _go,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: store.pending.isNotEmpty,
                label: Text('${store.pending.length}'),
                child: const Icon(Icons.inbox_outlined),
              ),
              label: 'Inbox',
            ),
            const NavigationDestination(
              icon: Icon(Icons.handshake_outlined),
              selectedIcon: Icon(Icons.handshake),
              label: 'Lending',
            ),
            const NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Reports',
            ),
          ],
        ),
      ),
    );
  }
}
