import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://egawdahosshpmcbzxmhe.supabase.co',
    anonKey: 'sb_publishable_vM0l8s8NEhHGy7-PObzLXg_Ff-xdhTZ',
  );
  runApp(const MyApp());
}

final db = Supabase.instance.client;

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Society App',
        theme: ThemeData(colorSchemeSeed: const Color(0xFF14633F)),
        home: StreamBuilder<AuthState>(
          stream: db.auth.onAuthStateChange,
          builder: (_, __) => db.auth.currentSession == null
              ? const LoginPage()
              : const HomePage(),
        ),
      );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final phone = TextEditingController();
  final otp = TextEditingController();
  bool sent = false;
  bool busy = false;

  Future<void> submit() async {
    final number = '+91${phone.text.trim()}';
    setState(() => busy = true);
    try {
      if (!sent) {
        await db.auth.signInWithOtp(phone: number);
        if (mounted) setState(() => sent = true);
      } else {
        await db.auth.verifyOTP(
            phone: number, token: otp.text.trim(), type: OtpType.sms);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Sign in')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            TextField(
              controller: phone,
              enabled: !sent,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: const InputDecoration(
                  labelText: 'Mobile number', prefixText: '+91 '),
            ),
            if (sent)
              TextField(
                controller: otp,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(labelText: 'OTP'),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy ? null : submit,
              child: Text(sent ? 'Verify' : 'Get OTP'),
            ),
            if (sent)
              TextButton(
                onPressed: () => setState(() => sent = false),
                child: const Text('Change number'),
              ),
          ]),
        ),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final data = Future.wait([
    db.from('rates').select().order('rate_date', ascending: false),
    db.from('passbook').select().order('entry_date', ascending: false),
  ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Society App'), actions: [
          IconButton(
              onPressed: () => db.auth.signOut(),
              icon: const Icon(Icons.logout)),
        ]),
        body: FutureBuilder(
          future: data,
          builder: (_, snap) {
            if (snap.hasError) return Center(child: Text('${snap.error}'));
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rates = snap.data![0];
            final book = snap.data![1];
            return ListView(children: [
              const ListTile(title: Text('Market rates')),
              for (final r in rates)
                ListTile(
                  title: Text('${r['crop']}'),
                  subtitle: Text(
                      'Min ₹${r['min_price']}  Max ₹${r['max_price']}  Avg ₹${r['avg_price']}'),
                ),
              const Divider(),
              const ListTile(title: Text('Passbook')),
              for (final p in book)
                ListTile(
                  title: Text('${p['type']}: ₹${p['amount']}'),
                  subtitle: Text('${p['entry_date']}  ${p['note'] ?? ''}'),
                ),
            ]);
          },
        ),
      );
}
