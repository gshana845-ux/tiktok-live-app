import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:math';
import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_trimmer/video_trimmer.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as pve;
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
    title: 'TikTok Live',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: black,
      colorScheme: const ColorScheme.dark(primary: gold, secondary: gold, surface: Color(0xFF171717)),
      useMaterial3: true,
    ),
    home: const HomePage(),
  );
}

class AuthChoicePage extends StatelessWidget {
  const AuthChoicePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: black,
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.play_circle_fill, color: gold, size: 76),
              const SizedBox(height: 22),
              const Text('TikTok Live', textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              const Text('Log in or create an account to continue',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 15)),
              const SizedBox(height: 42),
              SizedBox(height: 52, child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFE2C55), foregroundColor: Colors.white),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const AuthPage(initialCreateAccount: false))),
                child: const Text('Sign In', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)))),
              const SizedBox(height: 14),
              SizedBox(height: 52, child: OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: gold)),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const AuthPage(initialCreateAccount: true))),
                child: const Text('Sign Up', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)))),
            ],
          ),
        ),
      ),
    ),
  );
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, this.initialCreateAccount = false});
  final bool initialCreateAccount;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final phone = TextEditingController();
  final otp = TextEditingController();
  bool phoneMode = false, createAccount = false, busy = false;
  @override
  void initState() {
    super.initState();
    createAccount = widget.initialCreateAccount;
    phoneMode = false;
  }
  String? verificationId;
  String message = '';
  String? completePhoneNumber;
  String selectedCountryName = 'Pakistan';
  String selectedCountryIsoCode = 'PK';
  String selectedCallingCode = '+92';

  Future<void> chooseSignupCountry() async {
    String search = '';
    final selected = await showModalBottomSheet<Country>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF171717),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final matches = countries.where((country) {
            final q = search.trim().toLowerCase();
            return q.isEmpty || country.name.toLowerCase().contains(q) ||
                country.code.toLowerCase().contains(q) || country.dialCode.contains(q);
          }).toList();
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.78,
              child: Column(children: [
                const Padding(padding: EdgeInsets.all(16), child: Text('Select country or region',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: TextField(
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Search country or calling code',
                    prefixIcon: Icon(Icons.search, color: gold),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: gold)),
                  ),
                  onChanged: (value) => setSheetState(() => search = value),
                )),
                const SizedBox(height: 8),
                Expanded(child: ListView.builder(
                  itemCount: matches.length,
                  itemBuilder: (context, index) {
                    final country = matches[index];
                    return ListTile(
                      title: Text(country.name, style: const TextStyle(color: Colors.white)),
                      subtitle: Text(country.code, style: const TextStyle(color: Colors.white54)),
                      trailing: Text('+${country.dialCode}', style: const TextStyle(color: gold)),
                      onTap: () => Navigator.of(sheetContext).pop(country),
                    );
                  },
                )),
              ]),
            ),
          );
        },
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        selectedCountryName = selected.name;
        selectedCountryIsoCode = selected.code;
        selectedCallingCode = '+${selected.dialCode}';
      });
    }
  }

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
        try {
          await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
            'uid': user.uid, 'email': user.email, 'displayName': user.displayName,
            'photoURL': user.photoURL, 'provider': 'google',
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (profileError) {
          debugPrint('Google login succeeded; profile sync deferred: $profileError');
        }
      }
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = e.message ?? e.code);
    } catch (e) {
      debugPrint('Google sign-in detailed error: $e');
      if (mounted) setState(() => message = 'Google sign-in error: $e');
    } finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> facebookAuth() async {
    setState(() { busy = true; message = ''; });
    try {
      final loginResult = await FacebookAuth.instance.login(permissions: ['email', 'public_profile']);
      if (loginResult.status == LoginStatus.cancelled) {
        if (mounted) setState(() => message = 'Facebook login cancelled.');
        return;
      }
      if (loginResult.status != LoginStatus.success || loginResult.accessToken == null) {
        throw FirebaseAuthException(code: 'facebook-login-failed', message: loginResult.message ?? 'Facebook login was not completed.');
      }
      final credential = FacebookAuthProvider.credential(loginResult.accessToken!.tokenString);
      final result = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = result.user;
      if (user != null) {
        try {
          await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
            'uid': user.uid, 'email': user.email, 'displayName': user.displayName,
            'photoURL': user.photoURL, 'provider': 'facebook',
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (profileError) {
          debugPrint('Facebook login succeeded; profile sync deferred: $profileError');
        }
      }
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = e.message ?? e.code);
    } catch (e) {
      if (mounted) setState(() => message = 'Facebook login could not start: $e');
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
        try {
          await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
            'uid': user.uid, 'email': user.email, 'provider': 'apple',
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (profileError) {
          debugPrint('Apple login succeeded; profile sync deferred: $profileError');
        }
      }
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = e.message ?? e.code);
    } catch (e) {
      if (mounted) setState(() => message = 'Apple sign-in needs Apple Developer and Firebase Apple provider setup.');
    } finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> emailAuth() async {
    final emailValue = email.text.trim();
    if (createAccount && name.text.trim().isEmpty) {
      setState(() => message = 'Please enter your name.');
      return;
    }
    if (emailValue.isEmpty || !emailValue.contains('@')) {
      setState(() => message = 'Please enter a valid email address.');
      return;
    }
    if (password.text.length < 6) {
      setState(() => message = 'Password must be at least 6 characters.');
      return;
    }
    setState(() { busy = true; message = ''; });
    try {
      final auth = FirebaseAuth.instance;
      final result = createAccount
        ? await auth.createUserWithEmailAndPassword(email: email.text.trim(), password: password.text)
        : await auth.signInWithEmailAndPassword(email: email.text.trim(), password: password.text);
      final user = result.user;
      if (user != null) {
        if (createAccount) {
          await user.updateDisplayName(name.text.trim());
          await user.reload();
        }
        // Authentication must not be reported as failed just because the
        // optional Firestore profile write is blocked by security rules.
        try {
          await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
            'uid': user.uid, 'email': user.email, 'displayName': user.displayName,
            if (createAccount) 'country': selectedCountryName,
            if (createAccount) 'countryCode': selectedCountryIsoCode,
            if (createAccount) 'callingCode': selectedCallingCode,
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (profileError) {
          debugPrint('TikTok Live profile sync failed: $profileError');
        }
      }
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = e.message ?? e.code);
    } catch (e) {
      if (mounted) setState(() => message = 'Could not complete sign-in: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }


  Future<void> resetPassword() async {
    final emailValue = email.text.trim();
    if (emailValue.isEmpty || !emailValue.contains('@')) {
      setState(() => message = 'Enter your email address first to reset your password.');
      return;
    }
    setState(() { busy = true; message = ''; });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: emailValue);
      if (mounted) setState(() => message = 'Password reset link sent. Check your email.');
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = e.message ?? e.code);
    } catch (e) {
      if (mounted) setState(() => message = 'Could not send reset email. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> sendCode() async {
    final normalizedPhone = completePhoneNumber;
    if (normalizedPhone == null || normalizedPhone.trim().isEmpty) {
      setState(() => message = 'Select your country and enter a valid phone number.');
      return;
    }
    setState(() { busy = true; message = ''; });
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: normalizedPhone,
        verificationCompleted: (credential) async {
          try {
            await FirebaseAuth.instance.signInWithCredential(credential);
            if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
          } on FirebaseAuthException catch (e) {
            if (mounted) setState(() { message = e.message ?? e.code; busy = false; });
          } catch (e) {
            if (mounted) setState(() { message = 'Phone sign-in failed: $e'; busy = false; });
          }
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
        try {
          await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
            'uid': user.uid, 'phone': user.phoneNumber, 'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (profileError) {
          debugPrint('Phone login succeeded; profile sync deferred: $profileError');
        }
      }
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = e.message ?? e.code);
    } catch (e) {
      if (mounted) setState(() => message = 'Phone sign-in failed: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose(); email.dispose(); password.dispose(); phone.dispose(); otp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(child: LayoutBuilder(builder: (context, constraints) =>
      SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 46),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(alignment: Alignment.centerRight, child: IconButton(
              tooltip: 'Close',
              onPressed: () { if (Navigator.of(context).canPop()) Navigator.of(context).pop(); },
              icon: const Icon(Icons.close, color: Colors.white54, size: 28))),
            const SizedBox(height: 78),
            Text(createAccount ? 'Sign up for Tik Tok' : 'Log in to TikTok Live', textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            if (!createAccount)
              const Text('Welcome back! Log in to continue',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 14)),
            const SizedBox(height: 38),
            if (!createAccount)
              TextButton(
                onPressed: () => setState(() { phoneMode = !phoneMode; message = ''; verificationId = null; }),
                child: const Text('Use phone / email / username',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600))),
            if (!createAccount) const SizedBox(height: 24),
            if (!phoneMode) ...[
              if (createAccount) ...[
                TextField(controller: name, textCapitalization: TextCapitalization.words,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(hintText: 'Full name',
                    hintStyle: TextStyle(color: Colors.white60), prefixIcon: Icon(Icons.person_outline, color: Colors.white70),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)))),
                const SizedBox(height: 18),
              ],
              TextField(controller: email, keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Email address',
                  hintStyle: TextStyle(color: Colors.white60), prefixIcon: Icon(Icons.mail_outline, color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)))),
              const SizedBox(height: 18),
              TextField(controller: password, obscureText: true, style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Password', hintStyle: TextStyle(color: Colors.white60),
                  prefixIcon: Icon(Icons.lock_outline, color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)))),
              const SizedBox(height: 18),
              if (!createAccount)
                Align(alignment: Alignment.centerRight, child: TextButton(
                  onPressed: busy ? null : resetPassword,
                  child: const Text('Forgot password?', style: TextStyle(color: Color(0xFFD6AD55))))),
              SizedBox(height: 48, child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFE2C55), foregroundColor: Colors.white),
                onPressed: busy ? null : emailAuth,
                child: Text(busy ? 'Please wait...' : createAccount ? 'Create account' : 'Log in'))),
              TextButton(onPressed: busy ? null : () {
                if (createAccount) {
                  Navigator.of(context).pushReplacement(MaterialPageRoute(
                    builder: (_) => const AuthPage(initialCreateAccount: false)));
                } else {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const AuthPage(initialCreateAccount: true)));
                }
              },
                child: Text(createAccount ? 'Already have an account?  Log in' : 'New here? Create an account',
                  style: const TextStyle(color: Color(0xFFFE2C55), fontSize: 15))),
            ] else ...[
              IntlPhoneField(controller: phone, initialCountryCode: 'PK', disableLengthCheck: false,
                showDropdownIcon: true, showCountryFlag: true, dropdownIconPosition: IconPosition.trailing,
                dropdownTextStyle: const TextStyle(color: Colors.white, fontSize: 16),
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: const InputDecoration(hintText: 'Phone number', hintStyle: TextStyle(color: Colors.white60),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
                ), onChanged: (value) => completePhoneNumber = value.completeNumber,
                onCountryChanged: (country) => setState(() {
                  selectedCountryName = country.name;
                  selectedCountryIsoCode = country.code;
                  selectedCallingCode = '+${country.dialCode}';
                }),
              ),
              if (verificationId != null) ...[
                const SizedBox(height: 16),
                TextField(controller: otp, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(hintText: 'Enter 6-digit verification code',
                    hintStyle: TextStyle(color: Colors.white60),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)))),
              ],
              const SizedBox(height: 20),
              SizedBox(height: 48, child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFE2C55), foregroundColor: Colors.white),
                onPressed: busy ? null : verificationId == null ? sendCode : verifyCode,
                child: Text(busy ? 'Please wait...' : verificationId == null ? 'Continue' : 'Verify code'))),
              if (createAccount)
                const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('or',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)))
              else
                TextButton(onPressed: () => setState(() { phoneMode = false; message = ''; verificationId = null; }),
                  child: const Text('Use email instead', style: TextStyle(color: Colors.white70))),
              if (createAccount)
                OutlinedButton(
                  onPressed: busy ? null : () => setState(() { phoneMode = false; message = ''; verificationId = null; }),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white24)),
                  child: const Text('Continue with Email')),
            ],
            if (message.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFE2C55), fontSize: 13))),
            const SizedBox(height: 20),
            Row(children: const [
              Expanded(child: Divider(color: Colors.white24)),
              Padding(padding: EdgeInsets.symmetric(horizontal: 14), child: Text('or', style: TextStyle(color: Colors.white54, fontSize: 16))),
              Expanded(child: Divider(color: Colors.white24)),
            ]),
            const SizedBox(height: 18),
            _socialLoginButton(icon: const Icon(Icons.facebook, size: 25, color: Color(0xFF1877F2)),
              label: 'Continue with Facebook', onPressed: busy ? null : facebookAuth),
            const SizedBox(height: 10),
            _socialLoginButton(icon: const Icon(Icons.g_mobiledata, size: 30, color: Colors.white),
              label: 'Continue with Google', onPressed: busy ? null : googleAuth),
            const SizedBox(height: 10),
            _socialLoginButton(icon: const Icon(Icons.apple, size: 25, color: Colors.white),
              label: 'Continue with Apple', onPressed: busy ? null : appleAuth),
            if (createAccount)
              TextButton(onPressed: busy ? null : () {
                Navigator.of(context).pushReplacement(MaterialPageRoute(
                  builder: (_) => const AuthPage(initialCreateAccount: false)));
              }, child: const Text('Already have an account?  Log in',
                style: TextStyle(color: Colors.white70))),
            const SizedBox(height: 30),
            if (createAccount) ...[
              Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                const Text('By continuing with an account located in ',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.5)),
                TextButton(
                  onPressed: busy ? null : chooseSignupCountry,
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 3), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  child: Text('$selectedCountryName  ▾',
                    style: const TextStyle(color: gold, fontSize: 12, decoration: TextDecoration.underline)),
                ),
                const Text(' you agree to our',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.5)),
              ]),
              Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                TextButton(onPressed: () => _showLegalInfo('Terms of Service',
                  'By creating an account, you agree to use TikTok Live respectfully and lawfully. You are responsible for your account and the content you share. Do not post harmful, abusive, illegal, or infringing content. We may restrict accounts that violate these terms.'),
                  child: const Text('Terms of Service', style: TextStyle(color: Color(0xFFFE2C55), fontSize: 12))),
                const Text('and', style: TextStyle(color: Colors.white38, fontSize: 12)),
                TextButton(onPressed: () => _showLegalInfo('Privacy Policy',
                  'We use the information you provide, such as your email, phone number, profile details, and uploaded content, to operate the app. We do not display your private sign-in credentials publicly. You can contact the app team to request help with your account or data.'),
                  child: const Text('Privacy Policy', style: TextStyle(color: Color(0xFFFE2C55), fontSize: 12))),
              ]),
              const Text('You may receive updates via email, SMS or other messaging services and can opt out at any time.',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.5)),
              TextButton(onPressed: () => _showLegalInfo('Learn more',
                'Choose your country or region using the country selector beside the phone number. The selected country is used to show the correct calling code and region in this sign-up notice.'),
                child: const Text('Learn more', style: TextStyle(color: Color(0xFFFE2C55), fontSize: 12))),
            ] else
              const Text('By continuing, you agree to our Terms of Service and Privacy Policy.',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.5)),
            const SizedBox(height: 20),
            const Text('TikTok Live • Watch • Connect • Go Live', textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 12)),
          ]),
        ),
      ),
    )),
  );

  void _showLegalInfo(String title, String body) {
    showDialog<void>(context: context, builder: (context) => AlertDialog(
      backgroundColor: const Color(0xFF171717),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      content: SingleChildScrollView(child: Text(body, style: const TextStyle(color: Colors.white70, height: 1.5))),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(),
        child: const Text('Close', style: TextStyle(color: Color(0xFFFE2C55))))],
    ));
  }

  Widget _socialLoginButton({required Widget icon, required String label, required VoidCallback? onPressed}) =>
    SizedBox(height: 54, child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
      child: Row(children: [const SizedBox(width: 12), icon, const SizedBox(width: 28),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)))]),
    ));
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
    final pages = [const ForYouPage(), const FriendsPage(), const SizedBox.shrink(), const InboxPage(), const ProfilePage()];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: selected == 2 ? 0 : selected, children: pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.black,
        indicatorColor: Colors.transparent,
        selectedIndex: selected,
        onDestinationSelected: (i) async {
          if ((i == 4 || i == 3) && FirebaseAuth.instance.currentUser == null) {
            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthChoicePage()));
            if (FirebaseAuth.instance.currentUser == null) return;
          }
          if (i == 2) {
            if (FirebaseAuth.instance.currentUser == null) {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthChoicePage()));
              if (FirebaseAuth.instance.currentUser == null) return;
            }
            if (!mounted) return;
            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreateHubPage()));
            return;
          }
          if (mounted) setState(() => selected = i);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_filled), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'Friends'),
          NavigationDestination(icon: Icon(Icons.add_box, size: 32), label: 'Create'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Inbox'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}

class FriendsPage extends StatelessWidget {
  const FriendsPage({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: Text('Friends videos will appear here'));
}

class InboxPage extends StatelessWidget {
  const InboxPage({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: Text('Your messages and notifications will appear here'));
}
class LivePage extends StatefulWidget {
  const LivePage({super.key});
  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  final title = TextEditingController();
  final roomQuery = FirebaseFirestore.instance.collection('LiveRooms');

  Future<void> startRoom() async {
    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthChoicePage()));
      user = FirebaseAuth.instance.currentUser;
      if (user == null || !mounted) return;
    }
    final roomTitle = title.text.trim().isEmpty ? 'Live Room' : title.text.trim();
    final doc = await roomQuery.add({
      'hostUid': user.uid,
      'hostName': user.displayName ?? user.email ?? user.phoneNumber ?? 'Host',
      'title': roomTitle,
      'status': 'live',
      'viewerCount': 0,
      'guestUids': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LiveRoomPage(roomId: doc.id),
    ));
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('GO LIVE', style: TextStyle(color: gold, fontSize: 25, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    const Text('Create a room and chat with your audience'),
    const SizedBox(height: 14),
    TextField(controller: title, maxLength: 50,
      decoration: const InputDecoration(labelText: 'Live room title', border: OutlineInputBorder())),
    const SizedBox(height: 8),
    FilledButton.icon(onPressed: startRoom, icon: const Icon(Icons.wifi_tethering),
      label: const Text('CREATE LIVE ROOM')),
    const SizedBox(height: 24),
    const Text('LIVE ROOMS', style: TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: roomQuery.where('status', isEqualTo: 'live').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('Could not load live rooms. Check Firestore rules.');
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final rooms = snapshot.data!.docs;
        if (rooms.isEmpty) return const Padding(padding: EdgeInsets.all(20), child: Text('No one is live right now.'));
        return Column(children: rooms.map((room) {
          final data = room.data();
          return Card(color: const Color(0xFF171717), child: ListTile(
            leading: const Icon(Icons.radio_button_checked, color: Colors.red),
            title: Text((data['title'] ?? 'Live Room').toString()),
            subtitle: Text('Host: ${data['hostName'] ?? 'Creator'}  •  ${data['viewerCount'] ?? 0} viewers'),
            trailing: const Icon(Icons.chevron_right, color: gold),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => LiveRoomPage(roomId: room.id),
            )),
          ));
        }).toList());
      },
    ),
  ]);
}

class LiveRoomPage extends StatefulWidget {
  final String roomId;
  const LiveRoomPage({super.key, required this.roomId});
  @override
  State<LiveRoomPage> createState() => _LiveRoomPageState();
}

class _LiveRoomPageState extends State<LiveRoomPage> {
  final message = TextEditingController();
  final user = FirebaseAuth.instance.currentUser;
  DocumentReference<Map<String, dynamic>> get room => FirebaseFirestore.instance.collection('LiveRooms').doc(widget.roomId);
  CollectionReference<Map<String, dynamic>> get messages => room.collection('Messages');

  Future<void> sendMessage() async {
    final text = message.text.trim();
    if (text.isEmpty) return;
    if (user == null) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthChoicePage()));
      if (FirebaseAuth.instance.currentUser == null || !mounted) return;
    }
    message.clear();
    await messages.add({
      'uid': user!.uid,
      'name': user!.displayName ?? user!.email ?? user!.phoneNumber ?? 'Viewer',
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> endRoom() async {
    await room.update({'status': 'ended', 'endedAt': FieldValue.serverTimestamp()});
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('LIVE ROOM'), actions: [
      if (user?.uid != null)
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: room.snapshots(),
          builder: (context, snap) {
            final isHost = snap.data?.data()?['hostUid'] == user!.uid;
            return isHost ? IconButton(onPressed: endRoom, icon: const Icon(Icons.stop_circle), tooltip: 'End live') : const SizedBox.shrink();
          },
        ),
    ]),
    body: Column(children: [
      Expanded(flex: 3, child: Container(
        width: double.infinity, margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFF171717), borderRadius: BorderRadius.circular(16), border: Border.all(color: gold)),
        child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.videocam_off, color: gold, size: 58),
          SizedBox(height: 12),
          Text('Live room created', style: TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold)),
          SizedBox(height: 6),
          Padding(padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text('Room and chat are connected. Camera/video broadcasting will be enabled after the streaming service is configured.', textAlign: TextAlign.center)),
        ]),
      )),
      const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Align(
        alignment: Alignment.centerLeft, child: Text('LIVE CHAT', style: TextStyle(color: gold, fontWeight: FontWeight.bold)))),
      Expanded(flex: 2, child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: messages.orderBy('createdAt', descending: true).limit(100).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          return ListView(reverse: true, children: snapshot.data!.docs.map((doc) {
            final data = doc.data();
            return ListTile(dense: true, title: Text((data['name'] ?? 'Viewer').toString(), style: const TextStyle(color: gold, fontSize: 12)),
              subtitle: Text((data['text'] ?? '').toString()));
          }).toList());
        },
      )),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
        Expanded(child: TextField(controller: message, decoration: const InputDecoration(hintText: 'Write a comment...', border: OutlineInputBorder()))),
        IconButton(onPressed: sendMessage, icon: const Icon(Icons.send, color: gold)),
      ]))),
    ]),
  );
}

class ForYouPage extends StatefulWidget {
  const ForYouPage({super.key});
  @override
  State<ForYouPage> createState() => _ForYouPageState();
}
class _ForYouPageState extends State<ForYouPage> {
  String tab = 'For You';
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 4), child: Row(children: [
        const SizedBox(width: 4),
        for (final item in ['STEM', 'Community', 'Following', 'For You'])
          Expanded(child: GestureDetector(onTap: () => setState(() => tab = item),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(item, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 15, fontWeight: tab == item ? FontWeight.bold : FontWeight.w500,
                  color: tab == item ? Colors.white : Colors.white70)),
              const SizedBox(height: 8),
              Container(height: 3, width: tab == item ? 28 : 0, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3))),
            ]))),
        IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiscoverPage())),
          icon: const Icon(Icons.search, color: Colors.white, size: 30)),
      ])),
      Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('Videos').where('status', isEqualTo: 'published')
          .orderBy('createdAt', descending: true).limit(50).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Videos could not load. Check Firestore rules.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final videos = snapshot.data!.docs;
          if (videos.isEmpty) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.video_library, color: gold, size: 64),
            const SizedBox(height: 12), const Text('Your For You feed is waiting'),
            const SizedBox(height: 12), FilledButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UploadVideoPage())),
              icon: const Icon(Icons.upload), label: const Text('UPLOAD FIRST VIDEO')),
          ]));
          return PageView.builder(scrollDirection: Axis.vertical, itemCount: videos.length,
            itemBuilder: (context, index) => VideoFeedCard(videoId: videos[index].id, data: videos[index].data()));
        },
      )),
    ])),
  );
}


class CreateHubPage extends StatelessWidget {
  const CreateHubPage({super.key});

  void _openUpload(BuildContext context, {ImageSource source = ImageSource.gallery}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => UploadVideoPage(initialSource: source),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        Row(children: [
          IconButton(onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: Colors.white70, size: 30)),
          const Spacer(),
          const Text('CREATE', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const Spacer(),
          const SizedBox(width: 48),
        ]),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: _CreateActionCard(
            icon: Icons.add, title: 'New video', subtitle: 'Upload from gallery',
            onTap: () => _openUpload(context),
          )),
          const SizedBox(width: 12),
          Expanded(child: _CreateActionCard(
            icon: Icons.camera_alt_outlined, title: 'Camera', subtitle: 'Record a video',
            onTap: () => _openUpload(context, source: ImageSource.camera),
          )),
        ]),
        const SizedBox(height: 14),
        _CreateActionCard(
          icon: Icons.folder_open_outlined, title: 'Drafts',
          subtitle: 'Your saved drafts will appear here',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DraftsPage())),
        ),
        const SizedBox(height: 28),
        const Text('CREATE TOOLS', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _CreateToolChip(icon: Icons.content_cut, label: 'Trim & edit'),
          _CreateToolChip(icon: Icons.color_lens_outlined, label: 'Filters'),
          _CreateToolChip(icon: Icons.music_note, label: 'Add sound'),
          _CreateToolChip(icon: Icons.text_fields, label: 'Text overlay'),
          _CreateToolChip(icon: Icons.speed, label: 'Speed'),
        ]),
        const SizedBox(height: 28),
        const Text('Templates', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Choose a video first to open the editor and apply effects.',
          style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 14),
        SizedBox(height: 150, child: Row(children: [
          Expanded(child: _TemplateTile(title: 'Classic', subtitle: 'Clean look', icon: Icons.movie_creation_outlined)),
          const SizedBox(width: 10),
          Expanded(child: _TemplateTile(title: 'Vintage', subtitle: 'Warm tones', icon: Icons.photo_filter_outlined)),
          const SizedBox(width: 10),
          Expanded(child: _TemplateTile(title: 'Vivid', subtitle: 'Bright colors', icon: Icons.auto_awesome)),
        ])),
        const SizedBox(height: 22),
        SizedBox(height: 52, child: FilledButton.icon(
          onPressed: () => _openUpload(context),
          icon: const Icon(Icons.video_library_outlined),
          label: const Text('SELECT VIDEO'),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFE2C55), foregroundColor: Colors.white),
        )),
      ],
    )),
  );
}

class _CreateActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _CreateActionCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF202020),
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(18), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 30),
          const SizedBox(height: 18),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ],
      )),
    ),
  );
}

class _CreateToolChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _CreateToolChip({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, color: gold, size: 18),
    label: Text(label, style: const TextStyle(color: Colors.white)),
    backgroundColor: const Color(0xFF202020),
    side: BorderSide.none,
  );
}

class _TemplateTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  const _TemplateTile({required this.title, required this.subtitle, required this.icon});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: const Color(0xFF202020), borderRadius: BorderRadius.circular(14)),
    padding: const EdgeInsets.all(12),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: gold, size: 32),
      const SizedBox(height: 10),
      Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 11)),
    ]),
  );
}

class DraftsPage extends StatelessWidget {
  const DraftsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('Sign in to view drafts')));
    return Scaffold(
      appBar: AppBar(title: const Text('DRAFTS')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('Videos')
          .where('uid', isEqualTo: user.uid).where('status', isEqualTo: 'draft')
          .orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text('Drafts could not load. Check Firestore rules.'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          if (snap.data!.docs.isEmpty) return const Center(child: Text('No drafts yet', style: TextStyle(color: Colors.white60)));
          return ListView(children: snap.data!.docs.map((doc) => ListTile(
            leading: const Icon(Icons.video_library_outlined, color: gold),
            title: Text((doc.data()['caption'] ?? 'Untitled draft').toString()),
            subtitle: const Text('Saved draft'),
          )).toList());
        },
      ),
    );
  }
}

class UploadVideoPage extends StatefulWidget {
  final ImageSource initialSource;
  const UploadVideoPage({super.key, this.initialSource = ImageSource.gallery});
  @override
  State<UploadVideoPage> createState() => _UploadVideoPageState();
}

class _UploadVideoPageState extends State<UploadVideoPage> with WidgetsBindingObserver {
  final picker = ImagePicker();
  final caption = TextEditingController();
  CameraController? camera;
  List<CameraDescription> cameras = [];
  XFile? selectedVideo;
  Duration cameraDuration = const Duration(seconds: 15);
  bool recording = false, flashOn = false, front = false, uploading = false;
  double progress = 0;
  String? error;
  String mode = 'VIDEO', selectedLook = 'Original', ratio = '9:16';
  int timerSeconds = 0;

  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); _initCamera(); }

  Future<void> _initCamera() async {
    try {
      cameras = await availableCameras();
      if (cameras.isEmpty) throw Exception('No camera');
      final desc = cameras.firstWhere((x) => x.lensDirection == (front ? CameraLensDirection.front : CameraLensDirection.back), orElse: () => cameras.first);
      final old = camera;
      final next = CameraController(desc, ResolutionPreset.high, enableAudio: true);
      camera = next;
      await old?.dispose();
      await next.initialize();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => error = 'Camera permission not available. You can still select a video from Gallery.');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) { camera?.dispose(); camera = null; }
    if (state == AppLifecycleState.resumed) _initCamera();
  }

  Future<void> _switchCamera() async {
    if (recording || cameras.length < 2) return;
    setState(() => front = !front);
    await _initCamera();
  }

  Future<void> _flash() async {
    final c = camera;
    if (c == null || !c.value.isInitialized || recording) return;
    flashOn = !flashOn;
    await c.setFlashMode(flashOn ? FlashMode.torch : FlashMode.off);
    if (mounted) setState(() {});
  }

  Future<void> _record() async {
    final c = camera;
    if (c == null || !c.value.isInitialized || uploading) return;
    try {
      if (!recording) {
        if (timerSeconds > 0) await Future.delayed(Duration(seconds: timerSeconds));
        await c.startVideoRecording();
        if (mounted) setState(() => recording = true);
      } else {
        final file = await c.stopVideoRecording();
        if (mounted) setState(() => recording = false);
        await openEditor(file.path);
      }
    } catch (_) {
      if (mounted) setState(() { recording = false; error = 'Recording failed. Check camera and microphone permission.'; });
    }
  }

  Future<void> _photo() async {
    final c = camera;
    if (c == null || !c.value.isInitialized) return;
    try {
      await c.takePicture();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo captured')));
    } catch (_) { if (mounted) setState(() => error = 'Could not take photo.'); }
  }

  Future<void> _gallery() async {
    try {
      final file = await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 10));
      if (file != null && mounted) await openEditor(file.path);
    } catch (_) { if (mounted) setState(() => error = 'Could not open Gallery. Check permissions.'); }
  }

  Future<void> _choice(String title, List<String> options, String current, ValueChanged<String> change) async {
    final picked = await showModalBottomSheet<String>(context: context, backgroundColor: const Color(0xFF1B1B1B),
      builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(padding: const EdgeInsets.all(16), child: Text(title, style: const TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold))),
        ...options.map((v) => ListTile(title: Text(v), trailing: v == current ? const Icon(Icons.check, color: gold) : null, onTap: () => Navigator.pop(ctx, v))),
      ])));
    if (picked != null && mounted) setState(() => change(picked));
  }

  Future<void> openEditor(String path) async {
    final edited = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => VideoTrimEditorPage(videoPath: path)));
    if (edited != null && mounted) setState(() { selectedVideo = XFile(edited); error = null; });
  }

  Future<void> saveDraft() async => _sendVideo(draft: true);
  Future<void> upload() async => _sendVideo(draft: false);

  Future<void> _sendVideo({required bool draft}) async {
    final user = FirebaseAuth.instance.currentUser;
    final file = selectedVideo;
    if (user == null || file == null || uploading) return;
    setState(() { uploading = true; progress = 0; error = null; });
    try {
      final id = FirebaseFirestore.instance.collection('Videos').doc().id;
      final ref = FirebaseStorage.instance.ref().child('videos/' + user.uid + '/' + id + '.mp4');
      final task = ref.putFile(File(file.path), SettableMetadata(contentType: 'video/mp4'));
      task.snapshotEvents.listen((snap) { if (mounted && snap.totalBytes > 0) setState(() => progress = snap.bytesTransferred / snap.totalBytes); });
      final result = await task;
      final url = await result.ref.getDownloadURL();
      await FirebaseFirestore.instance.collection('Videos').doc(id).set({
        'videoUrl': url, 'caption': caption.text.trim(), 'uid': user.uid,
        'displayName': user.displayName ?? user.email ?? user.phoneNumber ?? 'Creator',
        'status': draft ? 'draft' : 'published', 'likes': 0, 'commentsCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => error = 'Upload failed. Check Firebase Storage and its rules.');
    } finally { if (mounted) setState(() => uploading = false); }
  }

  Widget _tool(String title, IconData icon, VoidCallback action) => InkWell(onTap: action,
    child: Padding(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(width: 9), Icon(icon, color: gold, size: 27),
      ])));

  Widget _mode(String label, bool active, VoidCallback action) => GestureDetector(onTap: action,
    child: Container(margin: const EdgeInsets.symmetric(horizontal: 3), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(color: active ? gold : Colors.transparent, borderRadius: BorderRadius.circular(22)),
      child: Text(label, style: TextStyle(color: active ? Colors.black : Colors.white, fontWeight: FontWeight.bold))));

  Widget _look(String label, IconData icon) => GestureDetector(onTap: () => setState(() => selectedLook = label),
    child: Column(children: [
      Container(width: 55, height: 55, decoration: BoxDecoration(shape: BoxShape.circle, color: selectedLook == label ? gold : Colors.black54, border: Border.all(color: Colors.white70, width: 2)),
        child: Icon(icon, color: selectedLook == label ? Colors.black : Colors.white)),
      const SizedBox(height: 3), Text(label, style: const TextStyle(color: Colors.white, fontSize: 10)),
    ]));

  ColorFilter get _lookColorFilter {
    switch (selectedLook) {
      case 'Mono':
        return const ui.ColorFilter.matrix(<double>[
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0, 0, 0, 1, 0,
        ]);
      case 'Warm':
        return const ui.ColorFilter.matrix(<double>[
          1.12, 0, 0, 0, 12,
          0, 1.02, 0, 0, 3,
          0, 0, 0.82, 0, -8,
          0, 0, 0, 1, 0,
        ]);
      case 'Vivid':
        return const ui.ColorFilter.matrix(<double>[
          1.25, -0.10, -0.10, 0, 0,
          -0.08, 1.20, -0.08, 0, 0,
          -0.08, -0.08, 1.25, 0, 0,
          0, 0, 0, 1, 0,
        ]);
      default:
        return const ui.ColorFilter.mode(Colors.transparent, BlendMode.dst);
    }
  }

  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); camera?.dispose(); caption.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final c = camera;
    return Scaffold(backgroundColor: Colors.black, body: SafeArea(child: Stack(children: [
      Positioned.fill(child: c != null && c.value.isInitialized
        ? ColorFiltered(colorFilter: _lookColorFilter, child: CameraPreview(c))
        : Container(color: const Color(0xFF080808), child: const Center(child: Icon(Icons.camera_alt_outlined, color: Colors.white24, size: 72)))),
      if (selectedVideo != null) Positioned(top: 75, left: 12, right: 12, child: Container(padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.black87, border: Border.all(color: gold), borderRadius: BorderRadius.circular(12)),
        child: Text('Edited video: ' + selectedVideo!.name, textAlign: TextAlign.center, style: const TextStyle(color: gold)))),
      Positioned(top: 8, left: 8, right: 8, child: Row(children: [
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white, size: 30)),
        const Spacer(),
        Container(decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(30)),
          child: TextButton.icon(onPressed: () => _choice('Add sound', ['Choose audio from device', 'No sound'], 'No sound', (_) {}),
            icon: const Icon(Icons.music_note, color: gold), label: const Text('Add sound', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)))),
        const Spacer(),
        IconButton(onPressed: _switchCamera, icon: const Icon(Icons.flip_camera_android, color: Colors.white, size: 30)),
      ])),
      Positioned(top: 82, right: 10, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        _tool(flashOn ? 'Flash on' : 'Flash off', flashOn ? Icons.flash_on : Icons.flash_off, _flash),
        _tool('Timer', Icons.timer_outlined, () => _choice('Timer', ['Off', '3 seconds', '10 seconds'], timerSeconds == 3 ? '3 seconds' : timerSeconds == 10 ? '10 seconds' : 'Off', (v) => timerSeconds = v == '3 seconds' ? 3 : v == '10 seconds' ? 10 : 0)),
        _tool('Layout', Icons.dashboard_outlined, () => _choice('Layout', ['Single', 'Split 2', 'Grid 3'], 'Single', (_) {})),
        _tool('Ratio', Icons.aspect_ratio, () => _choice('Ratio', ['9:16', '1:1', '16:9'], ratio, (v) => ratio = v)),
        _tool('Retouch', Icons.face_retouching_natural, () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Retouch controls will be added in the next editor update.')))),
        _tool('Teleprompter', Icons.notes, () { final ctrl = TextEditingController(); showDialog(context: context, builder: (ctx) => AlertDialog(backgroundColor: const Color(0xFF202020), title: const Text('Teleprompter'), content: TextField(controller: ctrl, maxLines: 4, decoration: const InputDecoration(hintText: 'Write your script...')), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done'))])); }),
      ])),
      if (error != null) Positioned(bottom: 220, left: 12, right: 12, child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.orangeAccent))),
      Positioned(left: 6, right: 6, bottom: 100, child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _mode('10m', cameraDuration == const Duration(minutes: 10), () => setState(() { cameraDuration = const Duration(minutes: 10); mode = 'VIDEO'; })),
          _mode('60s', cameraDuration == const Duration(seconds: 60), () => setState(() { cameraDuration = const Duration(seconds: 60); mode = 'VIDEO'; })),
          _mode('15s', cameraDuration == const Duration(seconds: 15), () => setState(() { cameraDuration = const Duration(seconds: 15); mode = 'VIDEO'; })),
          _mode('PHOTO', mode == 'PHOTO', () => setState(() => mode = 'PHOTO')),
          _mode('TEXT', mode == 'TEXT', () { final ctrl = TextEditingController(); showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('Text'), content: TextField(controller: ctrl), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done'))])); }),
        ]),
        const SizedBox(height: 12),
        const Align(alignment: Alignment.center, child: Text('Effects',
          style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold))),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _look('Mono', Icons.filter_b_and_w),
          _look('Warm', Icons.wb_sunny_outlined),
          GestureDetector(onTap: mode == 'PHOTO' ? _photo : _record, child: Container(width: 82, height: 82, padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 5)),
            child: Container(decoration: BoxDecoration(shape: BoxShape.circle, color: recording ? Colors.red : gold)))),
          _look('Vivid', Icons.auto_awesome),
          _look('Original', Icons.circle_outlined),
        ]),
      ])),
      Positioned(left: 12, right: 12, bottom: 8, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconButton(onPressed: _gallery, icon: const Icon(Icons.photo_library_outlined, color: Colors.white, size: 34)),
        TextButton(onPressed: () => setState(() => mode = 'VIDEO'), child: const Text('CAMERA', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 17))),
        TextButton(onPressed: _gallery, child: const Text('CREATE', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 17))),
      ])),
      if (selectedVideo != null) Positioned(left: 10, right: 10, bottom: 62, child: Column(children: [
        TextField(controller: caption, maxLength: 2200, maxLines: 2, decoration: const InputDecoration(filled: true, fillColor: Colors.black87, hintText: 'Write a caption...')),
        if (uploading) LinearProgressIndicator(value: progress, color: gold),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: uploading ? null : saveDraft, child: const Text('SAVE DRAFT'))),
          const SizedBox(width: 8),
          Expanded(child: FilledButton(onPressed: uploading ? null : upload, style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), child: Text(uploading ? 'UPLOADING...' : 'PUBLISH'))),
        ]),
      ])),
    ])));
  }
}

class VideoTrimEditorPage extends StatefulWidget {
  final String videoPath;
  const VideoTrimEditorPage({super.key, required this.videoPath});
  @override
  State<VideoTrimEditorPage> createState() => _VideoTrimEditorPageState();
}
class _VideoTrimEditorPageState extends State<VideoTrimEditorPage> {
  final Trimmer trimmer = Trimmer();
  double startValue = 0;
  double endValue = 0;
  bool playing = false;
  bool saving = false;
  String selectedEffect = 'none';
  final TextEditingController overlayController = TextEditingController();
  Color overlayColor = Colors.white;
  String? musicPath;
  String? musicName;
  double musicVolume = 0.8;
  double originalVolume = 0.8;
  double playbackSpeed = 1.0;
  String selectedFilter = 'none';
  late final Future<void> loadFuture;

  List<double>? get selectedColorMatrix {
    switch (selectedFilter) {
      case 'mono':
        return const [
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0, 0, 0, 1, 0,
        ];
      case 'sepia':
        return const [
          0.393, 0.769, 0.189, 0, 0,
          0.349, 0.686, 0.168, 0, 0,
          0.272, 0.534, 0.131, 0, 0,
          0, 0, 0, 1, 0,
        ];
      case 'warm':
        return const [
          1.08, 0, 0, 0, 0.02,
          0, 1.02, 0, 0, 0,
          0, 0, 0.90, 0, 0,
          0, 0, 0, 1, 0,
        ];
      case 'cool':
        return const [
          0.92, 0, 0, 0, 0,
          0, 1.02, 0, 0, 0,
          0, 0, 1.10, 0, 0.02,
          0, 0, 0, 1, 0,
        ];
      case 'vivid':
        return const [
          1.20, -0.10, -0.10, 0, 0,
          -0.10, 1.20, -0.10, 0, 0,
          -0.10, -0.10, 1.20, 0, 0,
          0, 0, 0, 1, 0,
        ];
      default:
        return null;
    }
  }

  VideoEffect? get chosenEffect {
    switch (selectedEffect) {
      case 'vhs': return const VideoEffect.vhs(intensity: 0.65);
      case 'oldFilm': return const VideoEffect.oldFilm(intensity: 0.7);
      case 'glitch': return const VideoEffect.glitch(intensity: 0.55);
      case 'filmGrain': return const VideoEffect.filmGrain(intensity: 0.6);
      case 'vignette': return const VideoEffect.vignette(intensity: 0.7);
      default: return null;
    }
  }

  @override
  void initState() {
    super.initState();
    loadFuture = trimmer.loadVideo(videoPath: widget.videoPath).then((_) {
      final duration = trimmer.videoPlayerController?.value.duration;
      if (duration != null && mounted) setState(() => endValue = duration.inMilliseconds.toDouble());
    });
  }

  @override
  void dispose() { overlayController.dispose(); trimmer.dispose(); super.dispose(); }

  Future<void> _chooseMusic() async {
    if (saving) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.path == null) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not access this audio file. Please choose a downloaded audio file.')),
      );
      return;
    }
    setState(() {
      musicPath = file.path;
      musicName = file.name;
    });
  }

  Future<Uint8List> _buildTextOverlay() async {
    const canvasSize = Size(1080, 1920);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final text = TextPainter(
      text: TextSpan(
        text: overlayController.text.trim(),
        style: TextStyle(
          color: overlayColor,
          fontSize: 76,
          fontWeight: FontWeight.bold,
          shadows: const [Shadow(color: Colors.black, blurRadius: 10, offset: Offset(2, 3))],
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 4,
    );
    text.layout(maxWidth: 960);
    text.paint(canvas, Offset((canvasSize.width - text.width) / 2, 1420));
    final picture = recorder.endRecording();
    final image = await picture.toImage(1080, 1920);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    if (data == null) throw Exception('Could not create text overlay.');
    return data.buffer.asUint8List();
  }

  Future<void> saveTrim() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      final effect = chosenEffect;
      final overlayText = overlayController.text.trim();
      final hasMusic = musicPath != null;
      if (effect == null && overlayText.isEmpty && !hasMusic && originalVolume == 1.0 && selectedFilter == 'none' && playbackSpeed == 1.0) {
        await trimmer.saveTrimmedVideo(
          startValue: startValue,
          endValue: endValue,
          onSave: (path) {
            if (!mounted) return;
            if (path == null) {
              setState(() => saving = false);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not export trimmed video.')));
            } else {
              Navigator.of(context).pop(path);
            }
          },
        );
      } else {
        final outputPath = '${Directory.systemTemp.path}/tiktok_live_${DateTime.now().microsecondsSinceEpoch}.mp4';
        final layers = <ImageLayer>[];
        if (overlayText.isNotEmpty) {
          final overlayBytes = await _buildTextOverlay();
          layers.add(ImageLayer(
            image: EditorLayerImage.memory(overlayBytes),
            offset: Offset.zero,
            size: const Size(1080, 1920),
          ));
        }
        final data = VideoRenderData(
          videoSegments: [
            VideoSegment(
              video: EditorVideo.file(File(widget.videoPath)),
              startTime: Duration(milliseconds: startValue.round()),
              endTime: Duration(milliseconds: endValue.round()),
              volume: originalVolume,
              playbackSpeed: playbackSpeed,
            ),
          ],
          effects: effect == null ? const [] : [effect],
          colorFilters: selectedColorMatrix == null
              ? const []
              : [pve.ColorFilter(matrix: selectedColorMatrix!)],
          imageLayers: layers,
          audioTracks: hasMusic
              ? [pve.VideoAudioTrack(path: musicPath!, volume: musicVolume, loop: true)]
              : const [],
          outputFormat: VideoOutputFormat.mp4,
        );
        await ProVideoEditor.instance.renderVideoToFile(outputPath, data);
        if (mounted) Navigator.of(context).pop(outputPath);
      }
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export edited video: $e')),
        );
      }
    }
  }

  Widget _effectChip(String label, String value) => ChoiceChip(
    label: Text(label),
    selected: selectedEffect == value,
    selectedColor: gold,
    labelStyle: TextStyle(
      color: selectedEffect == value ? black : Colors.white,
      fontWeight: FontWeight.w600,
    ),
    onSelected: saving ? null : (_) => setState(() => selectedEffect = value),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('TRIM & EFFECTS'),
      actions: [TextButton(onPressed: saving ? null : saveTrim, child: const Text('SAVE', style: TextStyle(color: gold, fontWeight: FontWeight.bold)))],
    ),
    body: FutureBuilder<void>(
      future: loadFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Could not load this video.'));
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        return Column(children: [
          if (saving) const LinearProgressIndicator(),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: selectedColorMatrix == null
                      ? VideoViewer(trimmer: trimmer)
                      : ColorFiltered(
                          colorFilter: ui.ui.ColorFilter.matrix(selectedColorMatrix!),
                          child: VideoViewer(trimmer: trimmer),
                        ),
                ),
                if (overlayController.text.trim().isNotEmpty)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 36, left: 20, right: 20),
                      child: Text(
                        overlayController.text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: overlayColor,
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          shadows: const [Shadow(color: Colors.black, blurRadius: 8)],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('ADD TEXT TO VIDEO', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: overlayController,
                maxLength: 80,
                maxLines: 1,
                decoration: const InputDecoration(
                  hintText: 'Type text to show on your video...',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) { if (mounted) setState(() {}); },
              ),
              Wrap(spacing: 8, children: [
                for (final color in [Colors.white, gold, Colors.redAccent, Colors.lightBlueAccent])
                  ChoiceChip(
                    label: Text(color == gold ? 'Gold' : color == Colors.white ? 'White' : color == Colors.redAccent ? 'Red' : 'Blue'),
                    selected: overlayColor == color,
                    selectedColor: gold,
                    onSelected: saving ? null : (_) => setState(() => overlayColor = color),
                  ),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('ADD MUSIC', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: Text(
                  musicName ?? 'No music selected',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70),
                )),
                TextButton.icon(
                  onPressed: saving ? null : _chooseMusic,
                  icon: const Icon(Icons.library_music),
                  label: Text(musicPath == null ? 'CHOOSE' : 'CHANGE'),
                ),
                if (musicPath != null)
                  IconButton(
                    tooltip: 'Remove music',
                    onPressed: saving ? null : () => setState(() { musicPath = null; musicName = null; }),
                    icon: const Icon(Icons.close),
                  ),
              ]),
              if (musicPath != null) ...[
                Text('Music volume  ${(musicVolume * 100).round()}%', style: const TextStyle(fontSize: 12)),
                Slider(
                  value: musicVolume,
                  min: 0,
                  max: 1,
                  divisions: 20,
                  activeColor: gold,
                  onChanged: saving ? null : (v) => setState(() => musicVolume = v),
                ),
              ],
              Text('Original video sound  ${(originalVolume * 100).round()}%', style: const TextStyle(fontSize: 12)),
              Slider(
                value: originalVolume,
                min: 0,
                max: 1,
                divisions: 20,
                activeColor: gold,
                onChanged: saving ? null : (v) => setState(() => originalVolume = v),
              ),
              const Text('Music is mixed into the exported video when you tap SAVE.', style: TextStyle(color: Colors.white54, fontSize: 11)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('VIDEO SPEED  ${playbackSpeed}x', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                for (final speed in [0.5, 0.75, 1.0, 1.5, 2.0])
                  ChoiceChip(
                    label: Text('${speed}x'),
                    selected: playbackSpeed == speed,
                    selectedColor: gold,
                    onSelected: saving ? null : (_) => setState(() => playbackSpeed = speed),
                  ),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('COLOR FILTERS', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Wrap(spacing: 7, runSpacing: 6, children: [
                for (final filter in ['none', 'mono', 'sepia', 'warm', 'cool', 'vivid'])
                  ChoiceChip(
                    label: Text(filter == 'none' ? 'Original' : filter.toUpperCase()),
                    selected: selectedFilter == filter,
                    selectedColor: gold,
                    onSelected: saving ? null : (_) => setState(() => selectedFilter = filter),
                  ),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('VIDEO EFFECTS', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _effectChip('None', 'none'),
                _effectChip('VHS', 'vhs'),
                _effectChip('Old Film', 'oldFilm'),
                _effectChip('Glitch', 'glitch'),
                _effectChip('Film Grain', 'filmGrain'),
                _effectChip('Vignette', 'vignette'),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: TrimViewer(
              trimmer: trimmer,
              viewerHeight: 56,
              viewerWidth: MediaQuery.of(context).size.width,
              maxVideoLength: const Duration(minutes: 3),
              onChangeStart: (value) => startValue = value,
              onChangeEnd: (value) => endValue = value,
              onChangePlaybackState: (value) { if (mounted) setState(() => playing = value); },
            ),
          ),
          IconButton(
            iconSize: 58,
            color: gold,
            onPressed: saving ? null : () async {
              final state = await trimmer.videoPlaybackControl(startValue: startValue, endValue: endValue);
              if (mounted) setState(() => playing = state);
            },
            icon: Icon(playing ? Icons.pause_circle : Icons.play_circle),
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Text('Drag the gold handles to choose your clip', style: TextStyle(color: Colors.white70)),
          ),
        ]);
      },
    ),
  );
}

class VideoFeedCard extends StatefulWidget {
  final String videoId;
  final Map<String, dynamic> data;
  const VideoFeedCard({super.key, required this.videoId, required this.data});
  @override
  State<VideoFeedCard> createState() => _VideoFeedCardState();
}
class _VideoFeedCardState extends State<VideoFeedCard> {
  VideoPlayerController? controller;
  bool failed = false;
  bool liked = false;
  bool following = false;
  bool actionBusy = false;

  DocumentReference<Map<String, dynamic>> get videoDoc =>
      FirebaseFirestore.instance.collection('Videos').doc(widget.videoId);
  User? get currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    final url = widget.data['videoUrl'] as String?;
    if (url != null && url.isNotEmpty) {
      controller = VideoPlayerController.networkUrl(Uri.parse(url))
        ..initialize().then((_) { if (mounted) setState(() {}); }).catchError((_) {
          if (mounted) setState(() => failed = true);
        });
    } else { failed = true; }
    _loadSocialState();
  }

  Future<void> _loadSocialState() async {
    final user = currentUser;
    final creatorId = (widget.data['uid'] ?? '').toString();
    if (user == null) return;
    try {
      final results = await Future.wait([
        videoDoc.collection('Likes').doc(user.uid).get(),
        if (creatorId.isNotEmpty && creatorId != user.uid)
          FirebaseFirestore.instance.collection('Users').doc(creatorId)
            .collection('Followers').doc(user.uid).get(),
      ]);
      if (!mounted) return;
      setState(() {
        liked = results.first.exists;
        if (results.length > 1) following = results[1].exists;
      });
    } catch (_) {}
  }

  Future<bool> _requireLogin() async {
    if (currentUser != null) return true;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthChoicePage()));
    if (!mounted) return false;
    await _loadSocialState();
    return currentUser != null;
  }

  Future<void> _toggleLike() async {
    if (actionBusy || !await _requireLogin()) return;
    final user = currentUser!;
    final likeRef = videoDoc.collection('Likes').doc(user.uid);
    setState(() => actionBusy = true);
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final like = await tx.get(likeRef);
        final video = await tx.get(videoDoc);
        final count = (video.data()?['likes'] as num?)?.toInt() ?? 0;
        if (like.exists) {
          tx.delete(likeRef);
          tx.update(videoDoc, {'likes': count > 0 ? count - 1 : 0});
        } else {
          tx.set(likeRef, {'uid': user.uid, 'createdAt': FieldValue.serverTimestamp()});
          tx.update(videoDoc, {'likes': count + 1});
        }
      });
      if (mounted) setState(() => liked = !liked);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Like could not be saved. Check Firestore rules.')));
    } finally { if (mounted) setState(() => actionBusy = false); }
  }

  Future<void> _showComments() async {
    if (!await _requireLogin()) return;
    final user = currentUser!;
    final input = TextEditingController();
    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: const Color(0xFF171717),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: SizedBox(height: MediaQuery.of(sheetContext).size.height * .65,
          child: Column(children: [
            const Padding(padding: EdgeInsets.all(16), child: Text('COMMENTS',
              style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
            Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: videoDoc.collection('Comments').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snap) {
                if (snap.hasError) return const Center(child: Text('Comments could not load.'));
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                if (snap.data!.docs.isEmpty) return const Center(child: Text('Be the first to comment'));
                return ListView(children: snap.data!.docs.map((d) {
                  final item = d.data();
                  return ListTile(title: Text((item['name'] ?? 'User').toString(),
                    style: const TextStyle(color: gold, fontSize: 12)),
                    subtitle: Text((item['text'] ?? '').toString()));
                }).toList());
              },
            )),
            SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(child: TextField(controller: input, maxLength: 500,
                  decoration: const InputDecoration(hintText: 'Write a comment', border: OutlineInputBorder()))),
                IconButton(icon: const Icon(Icons.send, color: gold), onPressed: () async {
                  final text = input.text.trim();
                  if (text.isEmpty) return;
                  await videoDoc.collection('Comments').add({
                    'uid': user.uid,
                    'name': user.displayName ?? user.email ?? user.phoneNumber ?? 'User',
                    'text': text, 'createdAt': FieldValue.serverTimestamp(),
                  });
                  await videoDoc.update({'commentsCount': FieldValue.increment(1)});
                  input.clear();
                }),
              ]))),
          ]),
        ),
      ),
    );
    input.dispose();
  }

  Future<void> _toggleFollow() async {
    final creatorId = (widget.data['uid'] ?? '').toString();
    if (creatorId.isEmpty || creatorId == currentUser?.uid || actionBusy) return;
    if (!await _requireLogin()) return;
    final user = currentUser!;
    final db = FirebaseFirestore.instance;
    final followRef = db.collection('Users').doc(creatorId)
      .collection('Followers').doc(user.uid);
    final followingRef = db.collection('Users').doc(user.uid)
      .collection('Following').doc(creatorId);
    setState(() => actionBusy = true);
    try {
      if (following) {
        await db.runTransaction((tx) async {
          tx.delete(followRef);
          tx.delete(followingRef);
        });
        if (mounted) setState(() => following = false);
      } else {
        await db.runTransaction((tx) async {
          tx.set(followRef, {'uid': user.uid, 'createdAt': FieldValue.serverTimestamp()});
          tx.set(followingRef, {'uid': creatorId, 'createdAt': FieldValue.serverTimestamp()});
        });
        if (mounted) setState(() => following = true);
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Follow could not be saved. Check Firestore rules.')));
    } finally { if (mounted) setState(() => actionBusy = false); }
  }

  @override
  void dispose() { controller?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final creatorId = (widget.data['uid'] ?? '').toString();
    final isOwnVideo = currentUser?.uid == creatorId;
    final caption = (widget.data['caption'] ?? '').toString();
    final height = MediaQuery.of(context).size.height;
    return SizedBox(height: height, child: Stack(fit: StackFit.expand, children: [
      Container(color: Colors.black, child: failed
        ? const Center(child: Icon(Icons.broken_image, color: gold, size: 48))
        : c == null || !c.value.isInitialized ? const Center(child: CircularProgressIndicator())
        : GestureDetector(onTap: () { setState(() { c.value.isPlaying ? c.pause() : c.play(); }); },
          child: Stack(fit: StackFit.expand, children: [
            FittedBox(fit: BoxFit.cover, child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c))),
            if (!c.value.isPlaying) const Center(child: Icon(Icons.play_circle, size: 64, color: Colors.white70)),
          ]))),
      Positioned(right: 10, bottom: 115, child: Column(children: [
        GestureDetector(onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfilePage())),
          child: const CircleAvatar(radius: 25, backgroundColor: Colors.white, child: Icon(Icons.person, color: Colors.black, size: 30))),
        if (!isOwnVideo && creatorId.isNotEmpty) IconButton(onPressed: actionBusy ? null : _toggleFollow,
          icon: Icon(following ? Icons.check_circle : Icons.add_circle, color: Colors.pinkAccent, size: 32)),
        const SizedBox(height: 8),
        IconButton(onPressed: actionBusy ? null : _toggleLike,
          icon: Icon(liked ? Icons.favorite : Icons.favorite, color: liked ? Colors.red : Colors.white, size: 34)),
        Text((widget.data['likes'] ?? 0).toString(), style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 10),
        IconButton(onPressed: _showComments, icon: const Icon(Icons.comment, color: Colors.white, size: 32)),
        Text((widget.data['commentsCount'] ?? 0).toString(), style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 10),
        const Icon(Icons.bookmark, color: Colors.white, size: 30),
        const SizedBox(height: 14),
        IconButton(onPressed: () async {
          final url = (widget.data['videoUrl'] ?? '').toString();
          if (url.isNotEmpty) await Share.share(caption.isEmpty ? url : '$caption\n$url');
        }, icon: const Icon(Icons.share, color: Colors.white, size: 32)),
      ])),
      Positioned(left: 16, right: 82, bottom: 26, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text((widget.data['displayName'] ?? 'Creator').toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        if (caption.isNotEmpty) Text(caption, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 8),
        const Row(children: [Icon(Icons.music_note, color: Colors.white, size: 15), SizedBox(width: 5), Text('Original sound', style: TextStyle(color: Colors.white, fontSize: 12))]),
      ])),
    ]));
  }
}
class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});
  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  final searchController = TextEditingController();
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: searchController,
              onChanged: (value) => setState(() => query = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search videos and creators',
                prefixIcon: const Icon(Icons.search, color: gold),
                suffixIcon: query.isEmpty ? null : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () { searchController.clear(); setState(() => query = ''); },
                ),
                filled: true,
                fillColor: const Color(0xFF171717),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('Videos')
                .where('status', isEqualTo: 'published')
                .orderBy('createdAt', descending: true).limit(100).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('Search is unavailable. Check Firestore rules and indexes.'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs.where((doc) {
                  if (query.isEmpty) return true;
                  final data = doc.data();
                  final caption = (data['caption'] ?? '').toString().toLowerCase();
                  final creator = (data['displayName'] ?? '').toString().toLowerCase();
                  return caption.contains(query) || creator.contains(query);
                }).toList();
                if (docs.isEmpty) return Center(
                  child: Text(query.isEmpty ? 'No videos to discover yet.' : 'No results for "$query".',
                    style: const TextStyle(color: Colors.white70)),
                );
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final caption = (data['caption'] ?? 'Video').toString();
                    final creator = (data['displayName'] ?? 'Creator').toString();
                    return Card(
                      color: const Color(0xFF171717),
                      child: ListTile(
                        leading: const CircleAvatar(backgroundColor: Color(0xFF29231A),
                          child: Icon(Icons.play_arrow, color: gold)),
                        title: Text(caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text('by $creator'),
                        trailing: const Icon(Icons.chevron_right, color: gold),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('DISCOVER VIDEO')),
                            body: VideoFeedCard(videoId: doc.id, data: data),
                          ),
                        )),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  DateTime? dateOfBirth;
  bool loadingDob = true;
  bool savingDob = false;
  final TextEditingController bioController = TextEditingController();
  bool loadingBio = true;
  bool savingBio = false;

  @override
  void initState() {
    super.initState();
    _loadDateOfBirth();
  }

  Future<void> _loadDateOfBirth() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => loadingDob = false);
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance.collection('Users').doc(user.uid).get();
      final profile = doc.data() ?? {};
      final value = profile['dateOfBirth'];
      if (value is String && value.isNotEmpty) {
        dateOfBirth = DateTime.tryParse(value);
      } else if (value is Timestamp) {
        dateOfBirth = value.toDate();
      }
      bioController.text = (profile['bio'] as String?) ?? '';
    } catch (_) {
      // Keep the profile usable if the profile document cannot be read.
    }
    if (mounted) setState(() { loadingDob = false; loadingBio = false; });
  }

  @override
  void dispose() {
    bioController.dispose();
    super.dispose();
  }

  Future<void> _editBio() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || savingBio) return;
    final controller = TextEditingController(text: bioController.text);
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('EDIT BIO'),
        content: TextField(
          controller: controller,
          maxLength: 80,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Tell people about yourself...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CANCEL')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('SAVE')),
        ],
      ),
    );
    controller.dispose();
    if (updated == null) return;
    setState(() => savingBio = true);
    try {
      await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
        'bio': updated,
        'bioUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) {
        setState(() => bioController.text = updated);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bio saved')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save bio: $e')));
    } finally {
      if (mounted) setState(() => savingBio = false);
    }
  }

  Future<void> _chooseDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: dateOfBirth ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'SELECT YOUR DATE OF BIRTH',
    );
    if (picked == null) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => savingDob = true);
    try {
      final value = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
        'dateOfBirth': value,
        'dateOfBirthUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) {
        setState(() => dateOfBirth = picked);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Date of birth saved')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save date of birth: $e')));
    } finally {
      if (mounted) setState(() => savingDob = false);
    }
  }

  int profileTab = 0;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(backgroundColor: Colors.black, body: Center(child: Column(
        mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.account_circle, color: gold, size: 70),
          const SizedBox(height: 12),
          const Text('Log in to view your profile'),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthChoicePage())),
            child: const Text('SIGN IN / SIGN UP')),
        ],
      )));
    }
    final userRef = FirebaseFirestore.instance.collection('Users').doc(user.uid);
    final videosQuery = FirebaseFirestore.instance.collection('Videos')
      .where('uid', isEqualTo: user.uid).where('status', isEqualTo: 'published')
      .orderBy('createdAt', descending: true);
    final dobText = dateOfBirth == null ? 'Add your date of birth' :
      '${dateOfBirth!.day.toString().padLeft(2, '0')}-${dateOfBirth!.month.toString().padLeft(2, '0')}-${dateOfBirth!.year}';
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(child: StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
        stream: userRef.snapshots(),
        builder: (context, profileSnap) {
          final data = profileSnap.data?.data() ?? {};
          final displayName = (data['displayName'] ?? user.displayName ?? user.email?.split('@').first ?? 'Creator').toString();
          final username = (data['username'] ?? '@${user.uid.substring(0, user.uid.length > 8 ? 8 : user.uid.length)}').toString();
          final photo = (data['photoURL'] ?? user.photoURL ?? '').toString();
          final bio = (data['bio'] ?? bioController.text).toString();
          return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
            stream: videosQuery.snapshots(),
            builder: (context, videoSnap) {
              final docs = videoSnap.data?.docs ?? [];
              final totalLikes = docs.fold<int>(0, (sum,d) => sum + ((d.data()['likes'] as num?)?.toInt() ?? 0));
              return CustomScrollView(slivers: [
                SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(children: [
                    IconButton(onPressed: _editBio, icon: const Icon(Icons.edit, color: Colors.white70)),
                    const Spacer(),
                    IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsPage())),
                      icon: const Icon(Icons.menu, color: Colors.white70, size: 30)),
                  ]))),
                SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(displayName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(username, style: const TextStyle(color: Colors.white54)),
                      const SizedBox(height: 22),
                      Row(children: [
                        StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
                          stream: userRef.collection('Following').snapshots(),
                          builder: (context, snap) => _profileStat(
                            (snap.data?.docs.length ?? 0).toString(), 'Following')),
                        StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
                          stream: userRef.collection('Followers').snapshots(),
                          builder: (context, snap) => _profileStat(
                            (snap.data?.docs.length ?? 0).toString(), 'Followers')),
                        _profileStat(totalLikes >= 1000 ? '${(totalLikes/1000).toStringAsFixed(1)}K' : totalLikes.toString(), 'Likes'),
                      ]),
                    ])),
                    Column(children: [
                      CircleAvatar(radius: 48, backgroundColor: const Color(0xFF292929),
                        backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                        child: photo.isEmpty ? const Icon(Icons.person, size: 54, color: Colors.white70) : null),
                      const SizedBox(height: 6),
                      OutlinedButton(onPressed: _editBio, child: const Text('Edit profile')),
                    ]),
                  ]))),
                SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(bio.isEmpty ? 'Add a bio to introduce yourself' : bio,
                      style: const TextStyle(color: Colors.white, fontSize: 15)),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsPage())),
                        icon: const Icon(Icons.stars, color: Colors.pinkAccent), label: const Text('TikTok Studio')),
                      OutlinedButton.icon(onPressed: _chooseDateOfBirth, icon: const Icon(Icons.cake_outlined),
                        label: Text('Birthday: $dobText')),
                    ]),
                  ]))),
                SliverToBoxAdapter(child: Row(children: [
                  _profileTab(Icons.grid_on, 0), _profileTab(Icons.lock_outline, 1),
                  _profileTab(Icons.repeat, 2), _profileTab(Icons.bookmark_border, 3),
                  _profileTab(Icons.favorite_border, 4),
                ])),
                if (profileTab == 0) ...[
                  if (videoSnap.connectionState == ConnectionState.waiting && docs.isEmpty)
                    const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())))
                  else if (docs.isEmpty)
                    const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(40), child: Center(child: Text('Your videos will appear here', style: TextStyle(color: Colors.white54)))))
                  else SliverPadding(padding: const EdgeInsets.only(top: 2), sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate((context,index) {
                      final item = docs[index].data();
                      final url = (item['videoUrl'] ?? '').toString();
                      return GestureDetector(onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
                        VideoFeedCard(videoId: docs[index].id, data: item))),
                        child: Stack(fit: StackFit.expand, children: [
                          Container(color: const Color(0xFF222222), child: const Center(child: Icon(Icons.play_circle_outline, color: Colors.white70, size: 34))),
                          Positioned(left: 6,bottom: 5,child: Row(children: [
                            const Icon(Icons.play_arrow, color: Colors.white, size: 17),
                            Text((item['views'] ?? 0).toString(), style: const TextStyle(color: Colors.white, fontSize: 12)),
                          ])),
                        ]),
                      );
                    }, childCount: docs.length),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 2, mainAxisSpacing: 2, childAspectRatio: .68),
                  )),
                ] else
                  SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(35), child: Center(child: Text(
                    ['','Private videos','Reposts','Saved videos','Liked videos'][profileTab],
                    style: const TextStyle(color: Colors.white54))))),
              ]);
            },
          );
        },
      )),
    );
  }

  Widget _profileStat(String value, String label) => Expanded(child: Column(children: [
    Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
    const SizedBox(height: 2),
    Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
  ]));

  Widget _profileTab(IconData icon, int index) => Expanded(child: InkWell(
    onTap: () => setState(() => profileTab = index),
    child: Container(padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: profileTab == index ? Colors.white : Colors.transparent, width: 2))),
      child: Icon(icon, color: profileTab == index ? Colors.white : Colors.white38, size: 25)),
  ));
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}
class _SettingsPageState extends State<SettingsPage> {
  bool loading = true;
  bool saving = false;
  bool privateAccount = false;
  bool activityStatus = true;
  bool allowComments = true;
  bool pushPreference = true;
  String? error;

  DocumentReference<Map<String, dynamic>>? get userDoc {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance.collection('Users').doc(user.uid);
  }

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      final doc = await userDoc?.get();
      final data = doc?.data() ?? {};
      if (!mounted) return;
      setState(() {
        privateAccount = data['privateAccount'] == true;
        activityStatus = data['activityStatus'] != false;
        allowComments = data['allowComments'] != false;
        pushPreference = data['pushPreference'] != false;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() { loading = false; error = 'Could not load settings. Check your connection.'; });
    }
  }

  Future<void> updateSetting(String key, bool value) async {
    final doc = userDoc;
    if (doc == null || saving) return;
    final previous = <String, bool>{
      'privateAccount': privateAccount,
      'activityStatus': activityStatus,
      'allowComments': allowComments,
      'pushPreference': pushPreference,
    }[key] ?? false;
    setState(() {
      saving = true;
      if (key == 'privateAccount') privateAccount = value;
      if (key == 'activityStatus') activityStatus = value;
      if (key == 'allowComments') allowComments = value;
      if (key == 'pushPreference') pushPreference = value;
      error = null;
    });
    try {
      await doc.set({key: value, 'settingsUpdatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    } catch (_) {
      if (mounted) {
        setState(() {
          if (key == 'privateAccount') privateAccount = previous;
          if (key == 'activityStatus') activityStatus = previous;
          if (key == 'allowComments') allowComments = previous;
          if (key == 'pushPreference') pushPreference = previous;
          error = 'Could not save. Check your Firestore security rules.';
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> showAccountInformation() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    Map<String, dynamic> profile = {};
    try {
      profile = (await userDoc?.get())?.data() ?? {};
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load account information.')),
        );
      }
      return;
    }
    if (!mounted) return;
    final created = user.metadata.creationTime;
    final createdText = created == null
        ? 'Not available'
        : '${created.day.toString().padLeft(2, '0')}-${created.month.toString().padLeft(2, '0')}-${created.year}';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF171717),
        title: const Text('ACCOUNT INFORMATION'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _accountInfoRow('Name', user.displayName ?? 'Not set'),
            _accountInfoRow('Email', user.email ?? 'Not linked'),
            _accountInfoRow('Phone', user.phoneNumber ?? 'Not linked'),
            _accountInfoRow('Country', (profile['country'] ?? 'Not set').toString()),
            _accountInfoRow('Member since', createdText),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  Widget _accountInfoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 105, child: Text(label, style: const TextStyle(color: Colors.white54))),
        Expanded(child: Text(value, style: const TextStyle(color: Colors.white))),
      ],
    ),
  );

  Widget settingTile({required IconData icon, required String title, required String subtitle, required String keyName, required bool value}) {
    return SwitchListTile(
      secondary: Icon(icon, color: gold),
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: saving ? null : (v) => updateSetting(keyName, v),
      activeColor: gold,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('SETTINGS & PRIVACY')),
    body: loading
      ? const Center(child: CircularProgressIndicator())
      : ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
          const ListTile(title: Text('ACCOUNT', style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
          ListTile(leading: const Icon(Icons.person_outline), title: const Text('Account information'), subtitle: Text(FirebaseAuth.instance.currentUser?.email ?? FirebaseAuth.instance.currentUser?.phoneNumber ?? 'Signed-in account'), trailing: const Icon(Icons.chevron_right), onTap: showAccountInformation),
          const Divider(),
          const ListTile(title: Text('PRIVACY', style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
          settingTile(icon: Icons.lock_outline, title: 'Private account', subtitle: 'Save your preference for a private profile', keyName: 'privateAccount', value: privateAccount),
          settingTile(icon: Icons.circle, title: 'Activity status', subtitle: 'Save whether you show as active', keyName: 'activityStatus', value: activityStatus),
          settingTile(icon: Icons.comment_outlined, title: 'Allow comments', subtitle: 'Save your comment preference', keyName: 'allowComments', value: allowComments),
          const Divider(),
          const ListTile(title: Text('NOTIFICATIONS', style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
          settingTile(icon: Icons.notifications_outlined, title: 'Notification preference', subtitle: 'Save your preference for app notifications', keyName: 'pushPreference', value: pushPreference),
          if (saving) const LinearProgressIndicator(),
          if (error != null) Padding(padding: const EdgeInsets.all(16), child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text('Log out'),
            onTap: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('These settings are saved to your account. Enforcing private profiles, comment restrictions and push delivery requires the matching feed and notification services.', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ),
        ]),
  );
}
