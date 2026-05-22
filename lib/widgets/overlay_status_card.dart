import 'package:flutter/material.dart';
import '../services/overlay_channel.dart';

class OverlayStatusCard extends StatefulWidget {
  const OverlayStatusCard({super.key});

  @override
  State<OverlayStatusCard> createState() => _OverlayStatusCardState();
}

class _OverlayStatusCardState extends State<OverlayStatusCard> {
  bool _isServiceRunning = false;
  bool _hasOverlayPermission = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkState();
  }

  Future<void> _checkState() async {
    final hasPermission = await OverlayChannel.instance
        .checkOverlayPermission();
    final isRunning = await OverlayChannel.instance.isServiceRunning();
    if (mounted) {
      setState(() {
        _hasOverlayPermission = hasPermission;
        _isServiceRunning = isRunning;
      });
    }
  }

  Future<void> _toggleOverlay() async {
    setState(() => _isLoading = true);

    if (!_hasOverlayPermission) {
      final granted = await OverlayChannel.instance.requestOverlayPermission();
      if (mounted) {
        setState(() => _hasOverlayPermission = granted);
        if (!granted) {
          _showPermissionDialog();
          setState(() => _isLoading = false);
          return;
        }
      }
    }

    if (_isServiceRunning) {
      await OverlayChannel.instance.stopService();
      if (mounted) setState(() => _isServiceRunning = false);
    } else {
      final success = await OverlayChannel.instance.startService();
      if (mounted) setState(() => _isServiceRunning = success);
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Permission Required'),
        content: const Text(
          'This app needs "Display over other apps" permission to show the word lookup bubble.\n\n'
          'Please go to:\n'
          'Settings → Apps → NextWord → Allow display over other apps',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isServiceRunning ? Colors.green : Colors.grey,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _isServiceRunning ? 'Overlay Active' : 'Overlay Inactive',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (_isServiceRunning)
                const Text(
                  'Tap the + button',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _toggleOverlay,
              icon: Icon(_isServiceRunning ? Icons.stop : Icons.play_arrow),
              label: Text(
                _isServiceRunning ? 'Stop Overlay' : 'Start Overlay',
                style: const TextStyle(fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isServiceRunning
                    ? Colors.redAccent
                    : Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
