import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'features/quick_scan/scan_page.dart';

import 'app/app_state.dart';
import 'app/theme.dart';
import 'features/bills/bills_screen.dart';
import 'features/calendar/calendar_screen.dart';
import 'features/home/home_screen.dart';
import 'features/more/more_screen.dart';
import 'features/quick_scan/quick_scan.dart';
import 'features/quick_scan/scan_bridge.dart';
import 'features/quick_scan/scan_amount.dart';
import 'features/quick_scan/quick_entry.dart';
import 'data/models.dart';
import 'features/report/report_screen.dart';
import 'widgets/ui_kit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await AppState.instance.load();
  runApp(const DompetkuApp());
}

@pragma('vm:entry-point')
Future<void> floatingEntry() async {
  WidgetsFlutterBinding.ensureInitialized();
  final data = await scanChannel.invokeMapMethod<String, dynamic>('take');
  if (data == null) {
    await scanChannel.invokeMethod<void>('return');
    return;
  }
  await initializeDateFormatting('id_ID', null);
  final bytes = data['image'] as Uint8List?;
  final income = data['action'] == 'income';
  final navigator = GlobalKey<NavigatorState>();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      navigatorKey: navigator,
      color: Colors.transparent,
      home: const Center(child: CircularProgressIndicator()),
    ),
  );
  await WidgetsBinding.instance.endOfFrame;
  int amount = 0;
  if (bytes != null) {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('scan.manual') == true) {
        final picked = await navigator.currentState!.push<int>(
          MaterialPageRoute(
            builder: (_) => ScanPage(bytes: bytes, manualFirst: true),
          ),
        );
        if (picked == null) {
          await scanChannel.invokeMethod<void>('return');
          return;
        }
        amount = picked;
      } else {
        amount = suggestedAmount(await readAmounts(bytes, false));
      }
    } catch (_) {
      // Allow manual entry when the image is unreadable.
    }
  }
  final context = navigator.currentState?.overlay?.context;
  if (context == null || !context.mounted) return;
  final saved = await showDialog<int>(
    context: context,
    barrierDismissible: false,
    builder: (_) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: SizedBox(
        width: 360,
        child: QuickEntry(
          compact: true,
          amount: amount,
          type: income ? TxType.income : TxType.expense,
        ),
      ),
    ),
  );
  if (saved != null) await scanChannel.invokeMethod<void>('saved');
  await scanChannel.invokeMethod<void>('return');
}

class DompetkuApp extends StatelessWidget {
  const DompetkuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'Dompetku',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: AppState.instance.themeMode,
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            if (!kIsWeb || child == null) {
              return child ?? const SizedBox.shrink();
            }
            return LayoutBuilder(
              builder: (ctx, c) {
                if (c.maxWidth <= 520) return child;
                final dark = Theme.of(ctx).brightness == Brightness.dark;
                return Container(
                  color: dark
                      ? const Color(0xFF020617)
                      : const Color(0xFFDCE6F4),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Container(
                    width: 420,
                    constraints: const BoxConstraints(maxHeight: 880),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(36),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.16),
                          blurRadius: 36,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: child,
                  ),
                );
              },
            );
          },
          home: const QuickScanHost(child: MainShell()),
        );
      },
    );
  }
}

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  static const _screens = [
    HomeScreen(),
    CalendarScreen(),
    BillsScreen(),
    ReportScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final tab = AppState.instance.currentTab;
        return Scaffold(
          extendBody: true,
          body: IndexedStack(index: tab, children: _screens),
          bottomNavigationBar: FloatingPillNav(
            currentIndex: tab,
            onTap: AppState.instance.setTab,
          ),
        );
      },
    );
  }
}
