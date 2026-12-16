import 'package:flutter/material.dart';

const Color _cardColor = Color(0xFF30261F);
const Color _accentColor = Color(0xFFD8B17B);
const Color _backgroundColor = Color(0xFF1A1411);

/// Name (editable), email (read only) and a password reset button.
class AccountDetailsForm extends StatefulWidget {
  final String initialName;
  final String email;
  final Future<void> Function(String name) onSaveName;
  final Future<void> Function() onResetPassword;

  const AccountDetailsForm({
    super.key,
    required this.initialName,
    required this.email,
    required this.onSaveName,
    required this.onResetPassword,
  });

  @override
  State<AccountDetailsForm> createState() => _AccountDetailsFormState();
}

class _AccountDetailsFormState extends State<AccountDetailsForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName,
  );

  bool _savingName = false;
  bool _sendingReset = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _saveName() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _savingName = true);
    try {
      await widget.onSaveName(_name.text.trim());
      if (mounted) _message("Name updated");
    } catch (error) {
      debugPrint("SAVE NAME ERROR: $error");
      if (mounted) _message("Failed to update name");
    } finally {
      if (mounted) setState(() => _savingName = false);
    }
  }

  Future<void> _resetPassword() async {
    setState(() => _sendingReset = true);
    try {
      await widget.onResetPassword();
      if (mounted) _message("Password reset email sent to ${widget.email}");
    } catch (error) {
      debugPrint("PASSWORD RESET ERROR: $error");
      if (mounted) _message("Failed to send password reset email");
    } finally {
      if (mounted) setState(() => _sendingReset = false);
    }
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white60),
      filled: true,
      fillColor: _cardColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _accentColor, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            cursorColor: _accentColor,
            decoration: _decoration("Name"),
            validator: (value) => value == null || value.trim().isEmpty
                ? "Please enter your name"
                : null,
          ),

          const SizedBox(height: 12),

          // Email can't be changed here, only shown
          TextFormField(
            initialValue: widget.email,
            enabled: false,
            style: const TextStyle(color: Colors.white54, fontSize: 16),
            decoration: _decoration("Email"),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton(
                    onPressed: _sendingReset ? null : _resetPassword,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _accentColor,
                      side: const BorderSide(color: _accentColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _sendingReset
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _accentColor,
                            ),
                          )
                        : const Text("Change Password"),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _savingName ? null : _saveName,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentColor,
                      foregroundColor: _backgroundColor,
                      disabledBackgroundColor: _accentColor.withValues(
                        alpha: 0.5,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _savingName
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _backgroundColor,
                            ),
                          )
                        : const Text(
                            "Save Name",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          const Text(
            "Change Password sends a reset link to your email.",
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
