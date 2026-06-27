import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/subject_models.dart';
import '../services/asset_sync_service.dart';

class DownloadSubjectDialog extends StatefulWidget {
  final SubjectMetadata subject;

  const DownloadSubjectDialog({super.key, required this.subject});

  @override
  State<DownloadSubjectDialog> createState() => _DownloadSubjectDialogState();
}

class _DownloadSubjectDialogState extends State<DownloadSubjectDialog> {
  double _progress = 0.0;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _startDownload();
  }

  Future<void> _startDownload() async {
    try {
      await AssetSyncService.instance.downloadSubjectData(
        widget.subject,
        onProgress: (p) {
          if (mounted) {
            setState(() {
              _progress = p;
            });
          }
        },
      );
      if (mounted) {
        Navigator.pop(context, true); // Success
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _hasError ? Icons.error_outline : Icons.cloud_download_rounded,
              size: 48,
              color: _hasError ? const Color(0xFFFF4B4B) : widget.subject.color,
            ).animate(onPlay: _hasError ? null : (c) => c.repeat(reverse: true))
             .scale(begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1), duration: 800.ms),
            
            const SizedBox(height: 16),
            
            Text(
              _hasError 
                  ? 'ডাউনলোড ব্যর্থ হয়েছে!' 
                  : '${widget.subject.displayName} ডাউনলোড হচ্ছে...',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            
            const SizedBox(height: 20),
            
            if (_hasError)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.subject.color,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  setState(() {
                    _hasError = false;
                    _progress = 0;
                  });
                  _startDownload();
                },
                child: const Text('আবার চেষ্টা করুন', style: TextStyle(color: Colors.white)),
              )
            else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 12,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(widget.subject.color),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${(_progress * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade600,
                ),
              )
            ],
            
            // Cancel button
            if (_hasError)
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('বাতিল', style: TextStyle(color: Colors.grey)),
              ),
          ],
        ),
      ),
    );
  }
}
