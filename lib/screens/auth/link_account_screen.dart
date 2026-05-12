import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../elder/home_screen.dart';
import '../caregiver/dashboard_screen.dart';
import '../../main.dart';
class LinkAccountScreen extends StatefulWidget {
  const LinkAccountScreen({super.key});

  @override
  State<LinkAccountScreen> createState() => _LinkAccountScreenState();
}

class _LinkAccountScreenState extends State<LinkAccountScreen> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _linkAccount() async {
    if (_codeController.text.trim().length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code must be 6 digits')));
      return;
    }

    final authService = Provider.of<AuthService>(context, listen: false);
    String? error = await authService.linkWithElder(_codeController.text.trim());
    
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Successfully linked!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;

    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Linking'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authService.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthWrapper()), 
                  (route) => false
                );
              }
            },
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (user.role == 'elder') ...[
              const Icon(Icons.connect_without_contact, size: 80, color: Colors.teal),
              const SizedBox(height: 24),
              const Text(
                'Your Linking Code',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.teal),
                ),
                child: Text(
                  user.linkingCode,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 8),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Share this code with your caregiver so they can link to your account and help manage your medicines.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const Spacer(),
              if (user.linkedUserId != null)
                const Card(
                  color: Colors.greenAccent,
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('✅ Account is linked with a Caregiver.', textAlign: TextAlign.center),
                  ),
                ),
              ElevatedButton(
                onPressed: () {
                   Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ElderHomeScreen()));
                },
                child: const Text('Continue to App'),
              ),
            ] else ...[
              const Icon(Icons.qr_code_scanner, size: 80, color: Colors.teal),
              const SizedBox(height: 24),
              const Text(
                'Link with Elder',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Enter the 6-digit code shown on the Elder\'s app to connect accounts.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _codeController,
                decoration: const InputDecoration(
                  labelText: '6-Digit Linking Code',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, letterSpacing: 4),
                maxLength: 6,
              ),
              const SizedBox(height: 24),
              authService.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _linkAccount,
                      child: const Text('Link Account'),
                    ),
              if (user.linkedUserId != null) ...[
                const SizedBox(height: 24),
                const Card(
                  color: Colors.greenAccent,
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('✅ Account is already linked with an Elder.', textAlign: TextAlign.center),
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () {
                     Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CaregiverDashboardScreen()));
                  },
                  child: const Text('Go to Dashboard'),
                ),
              ]
            ],
          ],
        ),
      ),
    );
  }
}
