import 'package:flutter/material.dart';

void main() => runApp(const TikTokLiveApp());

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
        appBarTheme: const AppBarTheme(
          backgroundColor: black,
          foregroundColor: gold,
          centerTitle: true,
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
    final pages = const [LivePage(), DiscoverPage(), ProfilePage()];
    return Scaffold(
      appBar: AppBar(
        title: const Text('TIKTOK LIVE',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
        actions: [
          IconButton(
            onPressed: () => _message('Notifications will be available soon.'),
            icon: const Icon(Icons.notifications_none),
          ),
        ],
      ),
      body: pages[selected],
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF141414),
        indicatorColor: gold.withOpacity(.18),
        selectedIndex: selected,
        onDestinationSelected: (i) => setState(() => selected = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.live_tv), label: 'Live'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Discover'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

class LivePage extends StatelessWidget {
  const LivePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [Color(0xFF292014), Color(0xFF111111)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: gold.withOpacity(.55)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('GO LIVE', style: TextStyle(color: gold, fontSize: 13, letterSpacing: 2)),
              SizedBox(height: 8),
              Text('Your stage is waiting',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              Text('Start connecting with your community.'),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text('LIVE NOW', style: TextStyle(color: gold, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
        const SizedBox(height: 12),
        _liveTile(context, 'Creator Room', 'Friendly chat • Demo room', Icons.person),
        _liveTile(context, 'Music Lounge', 'Music and conversation • Demo room', Icons.music_note),
        _liveTile(context, 'Gaming Zone', 'Games and fun • Demo room', Icons.sports_esports),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: gold,
            side: const BorderSide(color: gold),
            padding: const EdgeInsets.all(15),
          ),
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Live streaming needs a streaming server integration.')),
          ),
          icon: const Icon(Icons.videocam),
          label: const Text('START YOUR LIVE'),
        ),
      ],
    );
  }

  Widget _liveTile(BuildContext context, String title, String subtitle, IconData icon) {
    return Card(
      color: const Color(0xFF171717),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: gold.withOpacity(.16),
          child: Icon(icon, color: gold),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.play_circle_outline, color: gold),
        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This is a preview room. Live video is not connected yet.')),
        ),
      ),
    );
  }
}

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({super.key});
  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.explore, color: gold, size: 56),
        SizedBox(height: 14),
        Text('Discover', style: TextStyle(color: gold, fontSize: 24, fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        Text('Find creators and live rooms here. This starter screen is ready for the next development phase.',
            textAlign: TextAlign.center),
      ]),
    ),
  );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const CircleAvatar(radius: 42, backgroundColor: Color(0xFF302515),
          child: Icon(Icons.person, size: 46, color: gold)),
      const SizedBox(height: 14),
      const Text('Your Profile', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('Sign-in and account setup will be connected next.'),
      const SizedBox(height: 18),
      OutlinedButton(
        style: OutlinedButton.styleFrom(foregroundColor: gold, side: const BorderSide(color: gold)),
        onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Authentication is not connected in this demo.')),
        ),
        child: const Text('SIGN IN'),
      ),
    ]),
  );
}
