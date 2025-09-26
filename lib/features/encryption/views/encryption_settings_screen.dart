import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../viewmodels/encryption_viewmodel.dart';

class EncryptionSettingsScreen extends ConsumerStatefulWidget {
  const EncryptionSettingsScreen({super.key});

  @override
  ConsumerState<EncryptionSettingsScreen> createState() => _EncryptionSettingsScreenState();
}

class _EncryptionSettingsScreenState extends ConsumerState<EncryptionSettingsScreen> {
  @override
  void initState() {
    super.initState();
    // Load encryption status when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(encryptionViewModelProvider.notifier).checkEncryptionStatus();
    });
  }

  void _showPublicKey(BuildContext context, String publicKey) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Your Public Key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Share this key with others to enable encrypted conversations:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: SelectableText(
                publicKey,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: publicKey));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Public key copied to clipboard'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showResetConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Encryption'),
        content: const Text(
          'This will delete all your encryption keys and you will lose access to encrypted messages. This action cannot be undone.\n\nAre you sure you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(encryptionViewModelProvider.notifier).resetEncryption();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final encryptionState = ref.watch(encryptionViewModelProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('End-to-End Encryption'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Encryption Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          encryptionState.isInitialized 
                              ? Icons.security 
                              : Icons.security_update_warning,
                          color: encryptionState.isInitialized 
                              ? Colors.green 
                              : Colors.orange,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Encryption Status',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                encryptionState.isInitialized 
                                    ? 'Your messages are protected with end-to-end encryption'
                                    : 'Encryption is not set up',
                                style: TextStyle(
                                  color: encryptionState.isInitialized 
                                      ? Colors.green[700] 
                                      : Colors.orange[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    
                    if (!encryptionState.isInitialized) ...[
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: encryptionState.isLoading ? null : () {
                          ref.read(encryptionViewModelProvider.notifier).initializeEncryption();
                        },
                        child: encryptionState.isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Set Up Encryption'),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Encryption Info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How it works',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoItem(
                      icon: Icons.lock,
                      title: 'End-to-End Encrypted',
                      subtitle: 'Only you and the recipient can read messages',
                    ),
                    const SizedBox(height: 12),
                    _buildInfoItem(
                      icon: Icons.key,
                      title: 'Unique Keys',
                      subtitle: 'Each chat has its own encryption key',
                    ),
                    const SizedBox(height: 12),
                    _buildInfoItem(
                      icon: Icons.verified,
                      title: 'Message Verification',
                      subtitle: 'Messages are signed to prevent tampering',
                    ),
                  ],
                ),
              ),
            ),

            if (encryptionState.isInitialized) ...[
              const SizedBox(height: 16),

              // Key Management Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Key Management',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      ListTile(
                        leading: const Icon(Icons.share),
                        title: const Text('Share Public Key'),
                        subtitle: const Text('Share your key to enable encrypted chats'),
                        contentPadding: EdgeInsets.zero,
                        onTap: encryptionState.publicKey != null
                            ? () => _showPublicKey(context, encryptionState.publicKey!)
                            : null,
                      ),
                      
                      const Divider(),
                      
                      ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: const Text('Encryption Details'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text('Algorithm: AES-256-GCM'),
                            Text('Key Exchange: RSA-2048'),
                            Text('Active Chats: ${encryptionState.activeChatKeys}'),
                          ],
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Danger Zone Card
              Card(
                color: Colors.red[50],
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.warning,
                            color: Colors.red[700],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Danger Zone',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.red[700],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      ListTile(
                        leading: Icon(Icons.delete_forever, color: Colors.red[700]),
                        title: Text(
                          'Reset Encryption',
                          style: TextStyle(color: Colors.red[700]),
                        ),
                        subtitle: const Text('Delete all keys and disable encryption'),
                        contentPadding: EdgeInsets.zero,
                        onTap: () => _showResetConfirmation(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Error Display
            if (encryptionState.error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error, color: Colors.red[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        encryptionState.error!,
                        style: TextStyle(color: Colors.red[700]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.blue),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
