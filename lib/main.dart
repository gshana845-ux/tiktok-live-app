
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const TikTokLiveApp());
}

const gold = Color(0xFFD6AD55);
const black = Color(0xFF090909);

class TikTokLiveApp extends StatelessWidget {
  const TikTokLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TikTok Live',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: black,
        colorScheme: const ColorScheme.dark(
          primary: gold,
          secondary: gold,
          surface: Color(0xFF171717),
        ),
        useMaterial3: true,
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
  int selected = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [LivePage(), DiscoverPage(), ProfilePage()];

    return Scaffold(
      appBar: AppBar(
        title: const Text('TIKTOK LIVE',
            style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
      ),
      body: pages[selected],
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF141414),
        selectedIndex: selected,
        onDestinationSelected: (i) => setState(() => selected = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.live_tv), label: 'Live'),
          NavigationDestination(icon: Icon(Icons.explore), label: 'Discover'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class LivePage extends StatelessWidget {
  const LivePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('GO LIVE',
            style: TextStyle(color: gold, fontSize: 25)),
        const SizedBox(height: 15),
        const Text('Your stage is waiting'),
        const SizedBox(height: 25),
        const Text('LIVE NOW',
            style: TextStyle(color: gold, fontSize: 20)),
        for (final room in ['Creator Room', 'Music Lounge', 'Gaming Zone'])
          Card(
            color: const Color(0xFF171717),
            child: ListTile(
              leading: const Icon(Icons.play_circle, color: gold),
              title: Text(room),
              subtitle: const Text('Demo live room'),
            ),
          ),
        const SizedBox(height: 20),
        OutlinedButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Live streaming will be connected next.'),
              ),
            );
          },
          child: const Text('START YOUR LIVE'),
        ),
      ],
    );
  }
}

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text('DISCOVER',
          style: TextStyle(color: gold, fontSize: 28)),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text('YOUR PROFILE',
          style: TextStyle(color: gold, fontSize: 28)),
    );
  }
}
