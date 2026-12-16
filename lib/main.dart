import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'data/store.dart';
import 'ui/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.load();
  runApp(JobTrackerApp(store: store));
}

class JobTrackerApp extends StatelessWidget {
  const JobTrackerApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) => MaterialApp(
        title: 'متابع التقديمات',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(dark: store.dark),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: HomeScreen(store: store),
      ),
    );
  }
}
