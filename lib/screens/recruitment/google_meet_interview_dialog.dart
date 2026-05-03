import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

class GoogleMeetInterviewDialog extends StatefulWidget {
  final String candidateName;
  final bool isVideo;
  final VoidCallback onComplete;

  const GoogleMeetInterviewDialog({
    super.key,
    required this.candidateName,
    required this.isVideo,
    required this.onComplete,
  });

  @override
  State<GoogleMeetInterviewDialog> createState() => _GoogleMeetInterviewDialogState();
}

class _GoogleMeetInterviewDialogState extends State<GoogleMeetInterviewDialog> {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  bool _isMicMuted = false;
  bool _isVideoOff = false;
  int _seconds = 0;
  bool _isRecording = true;

  @override
  void initState() {
    super.initState();
    _isVideoOff = !widget.isVideo;
    if (widget.isVideo) {
      _initializeCamera();
    }
    _startTimer();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty) {
        // Use the front camera if available, otherwise first camera
        final frontCamera = cameras.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.front,
            orElse: () => cameras.first);
            
        _controller = CameraController(
          frontCamera,
          ResolutionPreset.medium,
          enableAudio: false, // We handle audio separately visually
        );

        await _controller!.initialize();
        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
          });
        }
      }
    } catch (e) {
      debugPrint('Camera initialization failed: $e');
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Camera unavailable: $e. Using simulated feed.')),
         );
      }
    }
  }

  void _startTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted || !_isRecording) return;
      setState(() => _seconds++);
      _startTimer();
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  String _formatDuration(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent, // Fullscreen feel
      insetPadding: EdgeInsets.zero,
      child: Scaffold(
        backgroundColor: const Color(0xFF202124), // Google Meet Dark Grey
        body: Stack(
          children: [
            // Main Content Area (Video or Avatar)
            Positioned.fill(
              bottom: 80, // Leave space for controls
              child: _buildMainContent(),
            ),

            // Top Bar (Meeting Code | Time)
            Positioned(
              top: 40,
              left: 20,
              right: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Row(
                    children: [
                      const Icon(Icons.lock_outline, color: Colors.white70, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Interview: ${widget.candidateName}',
                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ],
                   ),
                   Container(
                     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                     decoration: BoxDecoration(
                       color: Colors.black54,
                       borderRadius: BorderRadius.circular(4),
                     ),
                     child: Text(
                        _formatDuration(_seconds),
                       style: const TextStyle(color: Colors.white, fontSize: 12),
                     ),
                   ),
                ],
              ),
            ),

            // Bottom Control Bar
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 80,
              child: Container(
                color: const Color(0xFF202124),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildControlBtn(
                      icon: _isMicMuted ? Icons.mic_off : Icons.mic,
                      color: _isMicMuted ? Colors.red : const Color(0xFF3C4043),
                      iconColor: Colors.white,
                      onPressed: () => setState(() => _isMicMuted = !_isMicMuted),
                    ),
                    const SizedBox(width: 16),
                    _buildControlBtn(
                      icon: _isVideoOff ? Icons.videocam_off : Icons.videocam,
                      color: _isVideoOff ? Colors.red : const Color(0xFF3C4043),
                      iconColor: Colors.white,
                      onPressed: () {
                         setState(() {
                           _isVideoOff = !_isVideoOff;
                           if (!_isVideoOff && !_isCameraInitialized) {
                             _initializeCamera();
                           }
                         });
                      },
                    ),
                    const SizedBox(width: 16),
                     _buildControlBtn(
                      icon: Icons.call_end,
                      color: Colors.red,
                      iconColor: Colors.white,
                      width: 60, // Pill shape often used for End Call
                      onPressed: () {
                        setState(() => _isRecording = false);
                        Navigator.pop(context);
                        widget.onComplete();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    // 1. Real Camera Feed
    if (!_isVideoOff && _isCameraInitialized && _controller != null) {
      return Center(
          child: AspectRatio(
            aspectRatio: _controller!.value.aspectRatio,
            child: CameraPreview(_controller!),
          ),
      );
    }
    
    // 2. Simulated Video Feed (Fallback if Camera Fails but Video is ON)
    if (!_isVideoOff && !_isCameraInitialized) {
       return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2C3E50), Color(0xFF4CA1AF)], // Professional gradient
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               const Icon(Icons.videocam_off, size: 60, color: Colors.white54),
               const SizedBox(height: 16),
               const Text(
                'Camera Unavailable',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Simulating Video Feed for ${widget.candidateName}',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 40),
              // Add a "fake" moving element to show liveness
              SizedBox(
                width: 100,
                height: 4,
                child: LinearProgressIndicator(
                  backgroundColor: Colors.white24,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.greenAccent),
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    // 3. Audio Mode (Avatar)
    return Container(
      color: const Color(0xFF3C4043),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
             _buildPulsingAvatar(),
             const SizedBox(height: 16),
             Text(
              widget.candidateName,
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.normal),
            ),
             if (_isMicMuted)
             const Padding(
               padding: EdgeInsets.only(top: 8.0),
               child: Icon(Icons.mic_off, color: Colors.red, size: 20),
             ),
             if (!_isMicMuted)
              Padding(
                 padding: const EdgeInsets.only(top: 16.0),
                 child: Row(
                   mainAxisSize: MainAxisSize.min,
                   children: List.generate(3, (index) => 
                     Container(
                       margin: const EdgeInsets.symmetric(horizontal: 2),
                       width: 4,
                       height: 16 + (index * 4), // Simple static wave for now
                       decoration: BoxDecoration(
                         color: Colors.blueAccent,
                         borderRadius: BorderRadius.circular(2),
                       ),
                     )
                   ),
                 ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPulsingAvatar() {
    // Simple avatar for now, could animate scaling based on mic volume ideally
    return CircleAvatar(
      radius: 60,
      backgroundColor: Colors.purple.shade300,
      child: Text(
        widget.candidateName.isNotEmpty ? widget.candidateName[0].toUpperCase() : 'C',
        style: const TextStyle(fontSize: 48, color: Colors.white),
      ),
    );
  }

  Widget _buildControlBtn({
    required IconData icon,
    required Color color,
    required Color iconColor,
    required VoidCallback onPressed,
    double width = 50,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: width,
        height: 50,
        decoration: BoxDecoration(
          color: color,
          shape: width == 50 ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: width == 50 ? null : BorderRadius.circular(25),
        ),
        child: Icon(icon, color: iconColor, size: 24),
      ),
    );
  }
}
