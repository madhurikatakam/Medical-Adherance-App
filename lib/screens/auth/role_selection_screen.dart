import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'register_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String? _selectedRole;

  void _navigateToRegister() {
    if (_selectedRole == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterScreen(role: _selectedRole!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Your Role'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.teal,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'How will you use this app?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.teal),
              ).animate().fade().slideY(begin: 0.2, end: 0),
              const SizedBox(height: 48),
              
              // Elder Card
              _buildRoleCard(
                role: 'elder',
                title: 'Elder User',
                description: 'I want to manage my medicines and receive reminders.',
                icon: Icons.elderly,
              ).animate().fade(delay: 200.ms).slideX(begin: -0.2, end: 0),
              
              const SizedBox(height: 24),
              
              // Caregiver Card
              _buildRoleCard(
                role: 'caregiver',
                title: 'Caregiver',
                description: 'I want to monitor and help manage my loved one\'s schedule.',
                icon: Icons.health_and_safety,
              ).animate().fade(delay: 400.ms).slideX(begin: 0.2, end: 0),

              const Spacer(),
              
              ElevatedButton(
                onPressed: _selectedRole == null ? null : _navigateToRegister,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Continue', style: TextStyle(fontSize: 18)),
              ).animate(target: _selectedRole != null ? 1 : 0).scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard({required String role, required String title, required String description, required IconData icon}) {
    final isSelected = _selectedRole == role;
    
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = role),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isSelected ? Colors.teal.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.teal : Colors.grey.shade300,
            width: isSelected ? 3 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: Colors.teal.withOpacity(0.3),
                blurRadius: 15,
                spreadRadius: 2,
              )
            else
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 1,
              )
          ]
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected ? Colors.teal : Colors.teal.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: isSelected ? Colors.white : Colors.teal),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isSelected ? Colors.teal : Colors.black87)),
                  const SizedBox(height: 8),
                  Text(description, style: TextStyle(color: Colors.grey.shade600)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
