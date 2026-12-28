
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_vless/flutter_vless.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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

class ServerProfile {
  final String name;
  final String link;

  ServerProfile(this.name, this.link);

  Map<String, dynamic> toJson() => {
    'name': name,
    'link': link,
  };

  factory ServerProfile.fromJson(Map<String, dynamic> json) {
    return ServerProfile(
      json['name'],
      json['link'],
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final FlutterVless vpn;

  List<ServerProfile> profiles = [];
  int selectedIndex = 0;

  bool initialized = false;
  bool busy = false;

  VlessConnectionState connectionState =
      VlessConnectionState.disconnected;

  num downloadSpeed = 0;
  num uploadSpeed = 0;
  num downloaded = 0;
  num uploaded = 0;

  int ping = -1;
  Timer? pingTimer;

  @override
  void initState() {
    super.initState();

    vpn = FlutterVless(
      onStatusChanged: (status) {
        if (!mounted) return;

        setState(() {
          connectionState = status.connectionState;
          downloadSpeed = status.downloadSpeed;
          uploadSpeed = status.uploadSpeed;
          downloaded = status.download;
          uploaded = status.upload;
        });

        if (status.connectionState ==
            VlessConnectionState.connected) {
          _startPingTimer();
        } else {
          pingTimer?.cancel();
        }
      },
    );

    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('v2ray_profiles');

    if (saved != null) {
      try {
        final data = jsonDecode(saved) as List;

        if (!mounted) return;

        setState(() {
          profiles = data
              .map((e) => ServerProfile.fromJson(e))
              .toList();
        });
      } catch (_) {}
    }
  }

  Future<void> _saveProfiles() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'v2ray_profiles',
      jsonEncode(profiles.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _addProfile() async {
    final controller = TextEditingController();

    final link = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: panel,
        title: const Text('افزودن کانفیگ'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'لینک VLESS / VMess / Trojan',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('لغو'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, controller.text.trim());
            },
            child: const Text('افزودن'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (link == null || link.isEmpty) return;

    try {
      final parsed = FlutterVless.parse(link);

      final profile = ServerProfile(
        parsed.remark.isEmpty
            ? 'Server ${profiles.length + 1}'
            : parsed.remark,
        link,
      );

      setState(() {
        profiles.add(profile);
        selectedIndex = profiles.length - 1;
      });

      await _saveProfiles();

      _message('کانفیگ با موفقیت اضافه شد');
    } catch (e) {
      _message('لینک کانفیگ معتبر نیست');
    }
  }

  Future<void> _connect() async {
    if (profiles.isEmpty) {
      _message('ابتدا یک کانفیگ اضافه کن');
      await _addProfile();
      return;
    }

    if (busy) return;

    setState(() => busy = true);

    try {
      if (!initialized) {
        await vpn.initializeVless();
        initialized = true;
      }

      final profile = profiles[selectedIndex];
      final parsed = FlutterVless.parse(profile.link);

      final allowed = await vpn.requestPermission();

      if (!allowed) {
        _message('مجوز VPN صادر نشد');
        return;
      }

      await vpn.startVless(
        remark: parsed.remark,
        config: parsed.getFullConfiguration(),
      );

      _message('درخواست اتصال ارسال شد');
    } catch (e) {
      _message('خطا در اتصال: $e');
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> _disconnect() async {
    if (busy) return;

    setState(() => busy = true);

    try {
      await vpn.stopVless();

      pingTimer?.cancel();

      if (mounted) {
        setState(() {
          ping = -1;
          downloadSpeed = 0;
          uploadSpeed = 0;
        });
      }
    } catch (e) {
      _message('خطا در قطع اتصال: $e');
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> _toggleConnection() async {
    if (connectionState == VlessConnectionState.connected ||
        connectionState == VlessConnectionState.connecting) {
      await _disconnect();
    } else {
      await _connect();
    }
  }

  void _startPingTimer() {
    pingTimer?.cancel();

    _measurePing();

    pingTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _measurePing(),
    );
  }

  Future<void> _measurePing() async {
    try {
      final result = await vpn.getConnectedServerDelay();

      if (!mounted) return;

      setState(() {
        ping = result;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() => ping = -1);
    }
  }

  Future<void> _deleteProfile(int index) async {
    if (connectionState == VlessConnectionState.connected) {
      _message('ابتدا اتصال را قطع کن');
      return;
    }

    setState(() {
      profiles.removeAt(index);

      if (profiles.isEmpty) {
        selectedIndex = 0;
      } else if (selectedIndex >= profiles.length) {
        selectedIndex = profiles.length - 1;
      }
    });

    await _saveProfiles();
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: panel,
      ),
    );
  }

  String _formatSpeed(num bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB/s';
    }

    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB/s';
    }

    return '${bytes.toStringAsFixed(0)} B/s';
  }

  String _formatData(num bytes) {
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }

    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }

    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }

  Widget statCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Icon(icon, color: neon, size: 25),
            const SizedBox(height: 10),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: const TextStyle(color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    pingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isConnected =
        connectionState == VlessConnectionState.connected;

    final isConnecting =
        connectionState == VlessConnectionState.connecting;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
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
                  const Icon(Icons.security, color: neon),
                ],
              ),

              const SizedBox(height: 35),

              const Text(
                'وضعیت اتصال',
                style: TextStyle(color: Colors.white54),
              ),

              const SizedBox(height: 8),

              Text(
                isConnected
                    ? 'متصل هستید'
                    : isConnecting
                        ? 'در حال اتصال...'
                        : 'اتصال برقرار نیست',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isConnected ? neon : Colors.white,
                ),
              ),

              const SizedBox(height: 30),

              Center(
                child: GestureDetector(
                  onTap: busy ? null : _toggleConnection,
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
                          busy
                              ? Icons.hourglass_top
                              : isConnected
                                  ? Icons.pause
                                  : Icons.power_settings_new,
                          color: neon,
                          size: 65,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          busy
                              ? 'لطفاً صبر کن'
                              : isConnected
                                  ? 'قطع اتصال'
                                  : 'اتصال',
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

              const SizedBox(height: 30),

              Row(
                children: [
                  statCard(
                    'دانلود',
                    _formatSpeed(downloadSpeed),
                    Icons.download,
                  ),
                  const SizedBox(width: 12),
                  statCard(
                    'آپلود',
                    _formatSpeed(uploadSpeed),
                    Icons.upload,
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  statCard(
                    'پینگ',
                    ping >= 0 ? '$ping ms' : '--',
                    Icons.speed,
                  ),
                  const SizedBox(width: 12),
                  statCard(
                    'مصرف کل',
                    _formatData(downloaded + uploaded),
                    Icons.data_usage,
                  ),
                ],
              ),

              const SizedBox(height: 30),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'سرورها و کانفیگ‌ها',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _addProfile,
                    icon: const Icon(
                      Icons.add_circle,
                      color: neon,
                      size: 32,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              if (profiles.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: panel,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'هنوز کانفیگی اضافه نشده است',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54),
                  ),
                ),

              ...List.generate(profiles.length, (index) {
                final profile = profiles[index];

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: panel,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selectedIndex == index
                          ? neon
                          : Colors.white10,
                    ),
                  ),
                  child: ListTile(
                    onTap: () {
                      if (connectionState ==
                          VlessConnectionState.connected) {
                        _message('ابتدا اتصال را قطع کن');
                        return;
                      }

                      setState(() => selectedIndex = index);
                    },
                    leading: Icon(
                      Icons.dns,
                      color: selectedIndex == index
                          ? neon
                          : Colors.white54,
                    ),
                    title: Text(profile.name),
                    subtitle: Text(
                      selectedIndex == index
                          ? 'سرور انتخاب‌شده'
                          : 'برای انتخاب لمس کن',
                      style: const TextStyle(
                        color: Colors.white54,
                      ),
                    ),
                    trailing: IconButton(
                      onPressed: () => _deleteProfile(index),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.redAccent,
                      ),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _addProfile,
                  icon: const Icon(Icons.add, color: neon),
                  label: const Text(
                    'افزودن کانفیگ جدید',
                    style: TextStyle(color: neon),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: neon),
                    padding: const EdgeInsets.all(15),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
