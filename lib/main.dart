import 'package:flutter/material.dart';

void main() {
  runApp(const V2rayFre6App());
}

const Color neon = Color(0xFF00FF88);
const Color bg = Color(0xFF080C0A);
const Color panel = Color(0xFF111A15);

class V2rayFre6App extends StatelessWidget {
  const V2rayFre6App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'V2rayFre6',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
          primary: neon,
          secondary: neon,
          surface: panel,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool connected = false;
  int selectedTab = 0;

  Widget statCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Icon(icon, color: neon, size: 25),
            const SizedBox(height: 12),
            Text(value,
                style: const TextStyle(
                    fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Text(title, style: const TextStyle(color: Colors.white54)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 15),
              Row(
                children: [
                  const Icon(Icons.shield, color: neon, size: 34),
                  const SizedBox(width: 10),
                  const Text(
                    'V2rayFre6',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.settings, color: Colors.white70),
                ],
              ),
              const SizedBox(height: 35),
              const Text('وضعیت اتصال',
                  style: TextStyle(color: Colors.white54, fontSize: 15)),
              const SizedBox(height: 8),
              Text(
                connected ? 'متصل هستید' : 'اتصال برقرار نیست',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: connected ? neon : Colors.white,
                ),
              ),
              const Spacer(),
              Center(
                child: GestureDetector(
                  onTap: () {
                    setState(() => connected = !connected);
                  },
                  child: Container(
                    height: 180,
                    width: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: panel,
                      border: Border.all(color: neon, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: neon.withValues(alpha: 0.18),
                          blurRadius: 35,
                          spreadRadius: 8,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          connected ? Icons.pause : Icons.power_settings_new,
                          color: neon,
                          size: 65,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          connected ? 'قطع اتصال' : 'اتصال',
                          style: const TextStyle(
                            color: neon,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  statCard('دانلود', '0 KB/s', Icons.download),
                  const SizedBox(width: 12),
                  statCard('آپلود', '0 KB/s', Icons.upload),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  statCard('پینگ', '-- ms', Icons.speed),
                  const SizedBox(width: 12),
                  statCard('مصرف اینترنت', '0 MB', Icons.data_usage),
                ],
              ),
              const SizedBox(height: 25),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.dns, color: neon),
                    SizedBox(width: 12),
                    Text('هیچ کانفیگی انتخاب نشده'),
                    Spacer(),
                    Icon(Icons.add, color: neon),
                  ],
                ),
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }
}
