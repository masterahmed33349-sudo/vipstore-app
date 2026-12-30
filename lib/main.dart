import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

/// متجر VipStore
const String kStoreUrl = 'https://vip-eg.pages.dev/';
const String kStoreHost = 'vip-eg.pages.dev';

const Color kBg = Color(0xFF0B0E1A);
const Color kBg2 = Color(0xFF14182B);
const Color kAccent = Color(0xFFA855F7);
const Color kAccent2 = Color(0xFFEC4899);
const Color kMuted = Color(0xFF9AA3C7);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: kBg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const VipStoreApp());
}

class VipStoreApp extends StatelessWidget {
  const VipStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VipStore',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kAccent,
          brightness: Brightness.dark,
        ).copyWith(secondary: kAccent2),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kAccent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
    );
  }
}

/// شاشة البداية: شعار المتجر + اسمه، وبعدها WebView.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..forward();
  late final Animation<double> _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
  late final Animation<double> _scale = Tween<double>(begin: 0.82, end: 1.0).animate(
    CurvedAnimation(parent: _anim, curve: Curves.easeOutBack),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1500), _openStore);
  }

  void _openStore() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, __, ___) => const StoreScreen(),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            radius: 1.2,
            colors: [Color(0xFF241A52), kBg],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FadeTransition(
                opacity: _fade,
                child: ScaleTransition(
                  scale: _scale,
                  child: Container(
                    width: 136,
                    height: 136,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: kAccent.withOpacity(0.35),
                          blurRadius: 42,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: Image.asset('assets/icon.png', fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FadeTransition(
                opacity: _fade,
                child: const Text(
                  'VipStore',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FadeTransition(
                opacity: _fade,
                child: const Text(
                  'شحن ألعاب أونلاين بأسعار الجملة',
                  style: TextStyle(fontSize: 14, color: kMuted),
                ),
              ),
              const SizedBox(height: 36),
              FadeTransition(
                opacity: _fade,
                child: const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation<Color>(kAccent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// المتجر جوه WebView.
class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> with WidgetsBindingObserver {
  InAppWebViewController? _controller;
  late final PullToRefreshController _pullToRefresh;

  bool _firstLoadDone = false;
  bool _loading = true;
  double _progress = 0;
  bool _hasError = false;
  bool _askedPermissions = false;

  final InAppWebViewSettings _settings = InAppWebViewSettings(
    javaScriptEnabled: true,
    javaScriptCanOpenWindowsAutomatically: true,
    domStorageEnabled: true,
    databaseEnabled: true,
    thirdPartyCookiesEnabled: true,
    cacheEnabled: true,
    useShouldOverrideUrlLoading: true,
    useOnDownloadStart: true,
    mediaPlaybackRequiresUserGesture: false,
    supportMultipleWindows: false,
    supportZoom: false,
    allowFileAccess: true,
    allowContentAccess: true,
    useHybridComposition: true,
    disableDefaultErrorPage: true,
    allowsBackForwardNavigationGestures: false,
    mixedContentMode: MixedContentMode.MIXED_CONTENT_COMPATIBILITY_MODE,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pullToRefresh = PullToRefreshController(
      settings: PullToRefreshSettings(
        enabled: true,
        color: kAccent,
        backgroundColor: kBg2,
      ),
      onRefresh: () async {
        final controller = _controller;
        if (controller == null) {
          await _pullToRefresh.endRefreshing();
          return;
        }
        setState(() {
          _hasError = false;
          _loading = true;
        });
        await controller.reload();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _askPermissions());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _askPermissions();
  }

  /// صلاحية الكاميرا والمعرض عشان رفع صورة إثبات التحويل.
  Future<void> _askPermissions() async {
    if (_askedPermissions) return;
    _askedPermissions = true;
    try {
      final camera = await Permission.camera.status;
      if (camera.isDenied) await Permission.camera.request();
      final photos = await Permission.photos.status;
      if (photos.isDenied) await Permission.photos.request();
      final storage = await Permission.storage.status;
      if (storage.isDenied) await Permission.storage.request();
    } catch (_) {
      // لو الصلاحية مش مدعومة على النسخة دي من الأندرويد، سيبها للنظام.
    }
  }

  bool _isStoreUrl(Uri uri) {
    if (uri.scheme != 'https' && uri.scheme != 'http') return false;
    final host = uri.host.toLowerCase();
    if (host != kStoreHost) return false;
    final path = uri.path.toLowerCase();
    const downloadExtensions = ['.apk', '.pdf', '.zip', '.jpg', '.jpeg', '.png'];
    for (final ext in downloadExtensions) {
      if (path.endsWith(ext)) return false;
    }
    return true;
  }

  Future<void> _openOutside(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final isWeb = uri.scheme == 'http' || uri.scheme == 'https';
    try {
      final ok = await launchUrl(
        uri,
        mode: isWeb ? LaunchMode.externalApplication : LaunchMode.externalNonBrowserApplication,
      );
      if (!ok && isWeb) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (_) {
      try {
        await launchUrl(uri);
      } catch (_) {}
    }
  }

  Future<void> _retry() async {
    setState(() {
      _hasError = false;
      _loading = true;
      _progress = 0;
    });
    final controller = _controller;
    if (controller == null) return;
    await controller.loadUrl(urlRequest: URLRequest(url: WebUri(kStoreUrl)));
  }

  Future<void> _handleBack() async {
    final controller = _controller;
    if (controller != null) {
      try {
        if (await controller.canGoBack()) {
          await controller.goBack();
          return;
        }
      } catch (_) {}
    }
    if (!mounted) return;
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        backgroundColor: kBg2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('تقفل VipStore؟', style: TextStyle(color: Colors.white)),
        content: const Text(
          'لسه في حاجات ممكن تطلبها من المتجر. تحب تقفل التطبيق دلوقتي؟',
          style: TextStyle(color: kMuted, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('خليك', style: TextStyle(color: kMuted)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        backgroundColor: kBg,
        body: SafeArea(
          child: Stack(
            children: [
              InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri(kStoreUrl)),
                initialSettings: _settings,
                pullToRefreshController: _pullToRefresh,
                onWebViewCreated: (controller) {
                  _controller = controller;
                },
                onLoadStart: (controller, url) {
                  if (!mounted) return;
                  setState(() {
                    _loading = true;
                    _hasError = false;
                  });
                },
                onLoadStop: (controller, url) async {
                  await _pullToRefresh.endRefreshing();
                  if (!mounted) return;
                  setState(() {
                    _loading = false;
                    _firstLoadDone = true;
                  });
                },
                onProgressChanged: (controller, progress) {
                  if (!mounted) return;
                  setState(() => _progress = progress / 100);
                },
                onReceivedError: (controller, request, error) async {
                  if (request.isForMainFrame != true) return;
                  await _pullToRefresh.endRefreshing();
                  if (!mounted) return;
                  setState(() {
                    _hasError = true;
                    _loading = false;
                  });
                },
                onDownloadStartRequest: (controller, request) async {
                  await _openOutside(request.url.toString());
                },
                shouldOverrideUrlLoading: (controller, navigationAction) async {
                  final uri = navigationAction.request.url;
                  if (uri == null) return NavigationActionPolicy.ALLOW;
                  final parsed = Uri.tryParse(uri.toString());
                  if (parsed == null) return NavigationActionPolicy.ALLOW;
                  if (_isStoreUrl(parsed)) return NavigationActionPolicy.ALLOW;
                  await _openOutside(uri.toString());
                  return NavigationActionPolicy.CANCEL;
                },
              ),
              if (!_firstLoadDone && _loading && !_hasError) _firstLoadOverlay(),
              if (_firstLoadDone && _loading && !_hasError) _progressBar(),
              if (_hasError) _errorOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _progressBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: LinearProgressIndicator(
        value: _progress > 0 ? _progress : null,
        minHeight: 2.5,
        backgroundColor: Colors.transparent,
        valueColor: const AlwaysStoppedAnimation<Color>(kAccent),
      ),
    );
  }

  Widget _firstLoadOverlay() {
    return Container(
      color: kBg,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: kAccent.withOpacity(0.3), blurRadius: 30, spreadRadius: 2),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset('assets/icon.png', fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 22),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                valueColor: AlwaysStoppedAnimation<Color>(kAccent),
              ),
            ),
            const SizedBox(height: 14),
            const Text('بنفتح المتجر…', style: TextStyle(color: kMuted, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _errorOverlay() {
    return Container(
      color: kBg,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: kBg2,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF262E4D)),
              ),
              child: const Icon(Icons.wifi_off_rounded, color: kMuted, size: 38),
            ),
            const SizedBox(height: 22),
            const Text(
              'مفيش اتصال بالإنترنت',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 10),
            const Text(
              'اتأكد إن النت شغال أو جرّب شبكة تانية، وبعدها اضغط «حاول تاني».',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: kMuted, height: 1.7),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: const Text('حاول تاني'),
            ),
          ],
        ),
      ),
    );
  }
}
