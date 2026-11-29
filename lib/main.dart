import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:math';
import 'firebase_options.dart';

const gold = Color(0xFFD6AD55);
const black = Color(0xFF090909);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const TikTokLiveApp());
}

class TikTokLiveApp extends StatelessWidget {
  const TikTokLiveApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Live Stream',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: black,
      colorScheme: const ColorScheme.dark(primary: gold, secondary: gold, surface: Color(0xFF171717)),
      useMaterial3: true,
    ),
    home: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, state) {
        if (state.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return state.data == null ? const AuthPage() : const HomePage();
      },
    ),
  );
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final phone = TextEditingController();
  final otp = TextEditingController();
  bool phoneMode = false, createAccount = false, busy = false;
  String? verificationId;
  String message = '';

  Future<void> googleAuth() async {
    setState(() { busy = true; message = ''; });
    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return;
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final result = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = result.user;
      if (user != null) {
        await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
          'uid': user.uid, 'email': user.email, 'displayName': user.displayName,
          'photoURL': user.photoURL, 'provider': 'google',
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = e.message ?? e.code);
    } catch (e) {
      if (mounted) setState(() => message = 'Google sign-in failed. Check Firebase Google provider and SHA keys.');
    } finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> appleAuth() async {
    setState(() { busy = true; message = ''; });
    try {
      final rawNonce = List<int>.generate(32, (_) => Random.secure().nextInt(256))
          .map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      final nonce = sha256.convert(utf8.encode(rawNonce)).toString();
      final apple = await SignInWithApple.getAppleIDCredential(
        scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
        nonce: nonce,
      );
      final credential = OAuthProvider('apple.com').credential(
        idToken: apple.identityToken, rawNonce: rawNonce,
      );
      final result = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = result.user;
      if (user != null) {
        await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
          'uid': user.uid, 'email': user.email, 'provider': 'apple',
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = e.message ?? e.code);
    } catch (e) {
      if (mounted) setState(() => message = 'Apple sign-in needs Apple Developer and Firebase Apple provider setup.');
    } finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> emailAuth() async {
    setState(() { busy = true; message = ''; });
    try {
      final auth = FirebaseAuth.instance;
      final result = createAccount
        ? await auth.createUserWithEmailAndPassword(email: email.text.trim(), password: password.text)
        : await auth.signInWithEmailAndPassword(email: email.text.trim(), password: password.text);
      final user = result.user;
      if (user != null) {
        await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
          'uid': user.uid, 'email': user.email, 'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } on FirebaseAuthException catch (e) {
      setState(() => message = e.message ?? e.code);
    } catch (_) {
      setState(() => message = 'Login failed. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> sendCode() async {
    setState(() { busy = true; message = ''; });
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone.text.trim(),
        verificationCompleted: (credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
        },
        verificationFailed: (e) {
          if (mounted) setState(() { message = e.message ?? e.code; busy = false; });
        },
        codeSent: (id, token) {
          if (mounted) setState(() { verificationId = id; message = 'OTP sent. Check your phone.'; busy = false; });
        },
        codeAutoRetrievalTimeout: (id) => verificationId = id,
      );
    } catch (e) {
      if (mounted) setState(() { message = 'Could not send OTP. Check Firebase phone sign-in settings.'; busy = false; });
    }
  }

  Future<void> verifyCode() async {
    if (verificationId == null) return;
    setState(() { busy = true; message = ''; });
    try {
      final credential = PhoneAuthProvider.credential(verificationId: verificationId!, smsCode: otp.text.trim());
      final result = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = result.user;
      if (user != null) {
        await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
          'uid': user.uid, 'phone': user.phoneNumber, 'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } on FirebaseAuthException catch (e) {
      setState(() => message = e.message ?? e.code);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    email.dispose(); password.dispose(); phone.dispose(); otp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Icon(Icons.wifi_tethering, color: gold, size: 64),
          const SizedBox(height: 12),
          const Text('LIVE STREAM', textAlign: TextAlign.center,
            style: TextStyle(color: gold, fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Sign in to join the community', textAlign: TextAlign.center),
          const SizedBox(height: 28),
          SegmentedButton<bool>(
            segments: const [ButtonSegment(value: false, label: Text('Email')), ButtonSegment(value: true, label: Text('Phone'))],
            selected: {phoneMode},
            onSelectionChanged: (v) => setState(() { phoneMode = v.first; message = ''; }),
          ),
          const SizedBox(height: 20),
          if (!phoneMode) ...[
            TextField(controller: email, keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email address', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: password, obscureText: true,
              decoration: const InputDecoration(labelText: 'Password (6+ characters)', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            FilledButton(onPressed: busy ? null : emailAuth,
              child: Text(busy ? 'Please wait...' : createAccount ? 'CREATE ACCOUNT' : 'SIGN IN')),
            TextButton(onPressed: () => setState(() => createAccount = !createAccount),
              child: Text(createAccount ? 'Already registered? Sign in' : 'New here? Create account')),
          ] else ...[
            TextField(controller: phone, keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone number with country code (+92...)', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            if (verificationId != null)
              TextField(controller: otp, keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '6-digit OTP', border: OutlineInputBorder())),
            FilledButton(onPressed: busy ? null : verificationId == null ? sendCode : verifyCode,
              child: Text(busy ? 'Please wait...' : verificationId == null ? 'SEND OTP' : 'VERIFY OTP')),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : googleAuth,
            icon: const Icon(Icons.g_mobiledata, size: 28),
            label: const Text('CONTINUE WITH GOOGLE'),
          ),
          OutlinedButton.icon(
            onPressed: busy ? null : appleAuth,
            icon: const Icon(Icons.apple),
            label: const Text('CONTINUE WITH APPLE'),
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: gold)),
          ],
          const SizedBox(height: 18),
          const Text('Please follow community rules.', textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 12)),
        ]),
      ),
    ))),
  );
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
      appBar: AppBar(title: const Text('LIVE STREAM', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
        actions: [IconButton(tooltip: 'Sign out', onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout))]),
      body: pages[selected],
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF141414), selectedIndex: selected,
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
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('GO LIVE', style: TextStyle(color: gold, fontSize: 25)),
    const SizedBox(height: 15), const Text('Your stage is waiting'),
    const SizedBox(height: 25), const Text('LIVE ROOMS', style: TextStyle(color: gold, fontSize: 20)),
    for (final room in ['Creator Room', 'Music Lounge', 'Gaming Zone'])
      Card(color: const Color(0xFF171717), child: ListTile(
        leading: const Icon(Icons.play_circle, color: gold), title: Text(room), subtitle: const Text('Room preview'))),
    const SizedBox(height: 20),
    OutlinedButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Live video streaming is the next integration step.'))),
      child: const Text('START YOUR LIVE')),
  ]);
}

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: Text('DISCOVER', style: TextStyle(color: gold, fontSize: 28)));
}
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.account_circle, color: gold, size: 64),
    const SizedBox(height: 12),
    Text(FirebaseAuth.instance.currentUser?.email ?? FirebaseAuth.instance.currentUser?.phoneNumber ?? 'Your profile'),
  ]));
}
