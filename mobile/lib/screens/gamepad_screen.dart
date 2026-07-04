import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../widgets/touch_button.dart';
import '../widgets/virtual_joystick.dart';
import '../services/input_service.dart';
import 'rotate_screen.dart';

class GamepadScreen extends StatefulWidget {
  const GamepadScreen({super.key});

  @override
  State<GamepadScreen> createState() => _GamepadScreenState();
}

class _GamepadScreenState extends State<GamepadScreen> {
  final InputService inputService = InputService();
  final stt.SpeechToText _speech = stt.SpeechToText();
  
  bool _isDisposed = false;
  String? _currentlyHeldButton; 
  String _hudMessage = "Voice Active. Say 'Hold L1'";

  Future<void> _tapButton(String buttonId) async {
    await inputService.sendButtonPress(buttonId);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await inputService.sendButtonRelease(buttonId);
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _initAndStartSpeech();
    
    // listen to connection status changes
    _hudMessage = inputService.connectionStatus.value;
    inputService.connectionStatus.addListener(_onConnectionChanged);
  }

  void _onConnectionChanged() {
    if (mounted) {
      setState(() {
        _hudMessage = inputService.connectionStatus.value;
      });
    }
  }

  Future<void> _initAndStartSpeech() async {
    bool isAvailable = await _speech.initialize(
      onError: (val) async {
        if (!_isDisposed) {
          await Future.delayed(const Duration(milliseconds: 300));
          _startListening();
        }
      },
      onStatus: (status) async {
        if ((status == 'done' || status == 'notListening') && !_isDisposed) {
          await Future.delayed(const Duration(milliseconds: 300));
          if (!_isDisposed) _startListening();
        }
      },
    );

    if (isAvailable && !_isDisposed) {
      _startListening(); 
    }
  }

  void _startListening() async {
    if (_isDisposed) return;
    try {
      await _speech.listen(
        onResult: (result) => _processSpokenWords(result.recognizedWords),
        listenOptions: stt.SpeechListenOptions(
          cancelOnError: false, 
          partialResults: true,
          listenMode: stt.ListenMode.dictation, 
        ),
      );
    } catch (e) {
      debugPrint("Failed to start listening: $e");
    }
  }

  void _processSpokenWords(String spokenText) {
    String cleanText = spokenText.replaceAll(RegExp(r'[^\w\s]'), '').toLowerCase();
    List<String> words = cleanText.split(RegExp(r'\s+'));

    if ((words.contains('release') || words.contains('stop')) && _currentlyHeldButton != null) {
      inputService.sendButtonRelease(_currentlyHeldButton!);
      setState(() {
        _hudMessage = "Released $_currentlyHeldButton";
        _currentlyHeldButton = null;
      });
      _speech.cancel(); 
      _startListening();
      return; 
    }

    if (words.contains('hold')) {
      String? targetButtonId;
      if (cleanText.contains('l1') || cleanText.contains('l 1') || cleanText.contains('left bumper')) {
        targetButtonId = 'L1';
      } else if (cleanText.contains('l2') || cleanText.contains('l 2') || cleanText.contains('left trigger')) {
        targetButtonId = 'L2';
      } else if (cleanText.contains('r1') || cleanText.contains('r 1') || cleanText.contains('right bumper')) {
        targetButtonId = 'R1';
      } else if (cleanText.contains('r2') || cleanText.contains('r 2') || cleanText.contains('right trigger')) {
        targetButtonId = 'R2';
      }

      if (targetButtonId != null && targetButtonId != _currentlyHeldButton) {
        if (_currentlyHeldButton != null) inputService.sendButtonRelease(_currentlyHeldButton!);
        inputService.sendButtonPress(targetButtonId);
        setState(() {
          _currentlyHeldButton = targetButtonId;
          _hudMessage = "Holding $targetButtonId...";
        });
        _speech.cancel();
        _startListening();
      }
    }
  }

  void _showConnectionDialog() {
    final TextEditingController ipController = TextEditingController(text: inputService.host);
    
    // run discovery scan when dialog opens
    inputService.startDiscovery();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E2329),
          title: const Text('Connect to Server', style: TextStyle(color: Colors.white)),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Discovered Servers on Network:',
                  style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                
                // list of found servers
                ValueListenableBuilder<List<Map<String, String>>>(
                  valueListenable: inputService.discoveredServers,
                  builder: (context, servers, _) {
                    if (servers.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.0),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16, height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent),
                            ),
                            SizedBox(width: 10),
                            Text('Scanning network...', style: TextStyle(color: Colors.white30, fontSize: 13)),
                          ],
                        ),
                      );
                    }
                    return Container(
                      constraints: const BoxConstraints(maxHeight: 120),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: servers.length,
                        itemBuilder: (context, index) {
                          final server = servers[index];
                          return Card(
                            color: const Color(0xFF2A2F35),
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              dense: true,
                              title: Text(server['name']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              subtitle: Text(server['ip']!, style: const TextStyle(color: Colors.cyanAccent, fontSize: 11)),
                              trailing: const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.cyanAccent),
                              onTap: () {
                                inputService.connectToHost(server['ip']!);
                                Navigator.of(context).pop();
                              },
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
                
                const Divider(color: Colors.white24, height: 24),
                const Text(
                  'Or enter IP address manually:',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ipController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'e.g. 192.168.1.100',
                    hintStyle: TextStyle(color: Colors.white30),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.cyanAccent),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.cyanAccent, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () {
                inputService.startDiscovery();
              },
              child: const Text('Scan Again', style: TextStyle(color: Colors.cyanAccent)),
            ),
            TextButton(
              onPressed: () {
                final ip = ipController.text.trim();
                if (ip.isNotEmpty) {
                  inputService.connectToHost(ip);
                }
                Navigator.of(context).pop();
              },
              child: const Text('Connect', style: TextStyle(color: Colors.cyanAccent)),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    _speech.cancel();
    inputService.connectionStatus.removeListener(_onConnectionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).orientation == Orientation.portrait) {
      return const RotateDeviceScreen();
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // bg image
          Center(
            child: Opacity(
              opacity: 0.4,
              child: Image.asset(
                'assets/controller_bg.png',
                width: 450,
                fit: BoxFit.contain,
              ),
            ),
          ),

          // top bar controls
          Positioned(
            left: 20,
            right: 20,
            top: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.copy, color: Colors.white54, size: 32),
                      onPressed: () => _tapButton('SELECT'),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.wifi, color: Colors.cyanAccent, size: 32),
                      onPressed: _showConnectionDialog,
                    ),
                  ],
                ),
                Container(
                  constraints: const BoxConstraints(minWidth: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    color: _currentlyHeldButton != null 
                        ? Colors.red.withValues(alpha: 0.3) 
                        : const Color(0xFF1E2329).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: _currentlyHeldButton != null ? Colors.redAccent : Colors.cyanAccent,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    _hudMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _currentlyHeldButton != null ? Colors.white : Colors.cyanAccent, 
                      fontSize: 14, 
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white54, size: 32),
                  onPressed: () => _tapButton('START'),
                ),
              ],
            ),
          ),

          // shoulder bumpers
          Positioned(
            left: 20,
            top: 75,
            child: Row(
              children: [
                TouchButton(
                  width: 70, height: 40,
                  color: Colors.cyanAccent,
                  onPressed: () => inputService.sendButtonPress('L2'),
                  onReleased: () => inputService.sendButtonRelease('L2'),
                  child: const Text('L2', style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 14)),
                ),
                const SizedBox(width: 10),
                TouchButton(
                  width: 70, height: 40,
                  color: Colors.white70,
                  onPressed: () => inputService.sendButtonPress('L1'),
                  onReleased: () => inputService.sendButtonRelease('L1'),
                  child: const Text('L1', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ],
            ),
          ),

          Positioned(
            right: 20,
            top: 75,
            child: Row(
              children: [
                TouchButton(
                  width: 70, height: 40,
                  color: Colors.white70,
                  onPressed: () => inputService.sendButtonPress('R1'),
                  onReleased: () => inputService.sendButtonRelease('R1'),
                  child: const Text('R1', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 14)),
                ),
                const SizedBox(width: 10),
                TouchButton(
                  width: 70, height: 40,
                  color: Colors.cyanAccent,
                  onPressed: () => inputService.sendButtonPress('R2'),
                  onReleased: () => inputService.sendButtonRelease('R2'),
                  child: const Text('R2', style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ],
            ),
          ),

          // left stick
          Positioned(
            left: 30,
            bottom: 120,
            child: VirtualJoystick(onUpdate: (x, y) => inputService.sendJoystickUpdate('LEFT', x, -y)),
          ),

          // dpad
          Positioned(
            left: 170,
            bottom: 25,
            child: _buildDPad(),
          ),

          // right stick
          Positioned(
            right: 180,
            bottom: 25,
            child: VirtualJoystick(onUpdate: (x, y) => inputService.sendJoystickUpdate('RIGHT', x, -y)),
          ),

          // action buttons
          Positioned(
            right: 30,
            bottom: 120,
            child: _buildActionButtons(),
          ),
        ],
      ),
    );
  }

  Widget _buildDPad() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TouchButton(width: 45, height: 45, color: Colors.grey, onPressed: () => inputService.sendButtonPress('DPAD_UP'), onReleased: () => inputService.sendButtonRelease('DPAD_UP'), child: const Icon(Icons.keyboard_arrow_up, color: Colors.grey, size: 28)),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TouchButton(width: 45, height: 45, color: Colors.grey, onPressed: () => inputService.sendButtonPress('DPAD_LEFT'), onReleased: () => inputService.sendButtonRelease('DPAD_LEFT'), child: const Icon(Icons.keyboard_arrow_left, color: Colors.grey, size: 28)),
            const SizedBox(width: 35),
            TouchButton(width: 45, height: 45, color: Colors.grey, onPressed: () => inputService.sendButtonPress('DPAD_RIGHT'), onReleased: () => inputService.sendButtonRelease('DPAD_RIGHT'), child: const Icon(Icons.keyboard_arrow_right, color: Colors.grey, size: 28)),
          ],
        ),
        TouchButton(width: 45, height: 45, color: Colors.grey, onPressed: () => inputService.sendButtonPress('DPAD_DOWN'), onReleased: () => inputService.sendButtonRelease('DPAD_DOWN'), child: const Icon(Icons.keyboard_arrow_down, color: Colors.grey, size: 28)),
      ],
    );
  }

  Widget _buildActionButtons() {
    return SizedBox(
      width: 140, height: 140,
      child: Stack(
        children: [
          Positioned(top: 0, left: 45, child: TouchButton(width: 50, height: 50, color: Colors.yellow, onPressed: () => inputService.sendButtonPress('Y'), onReleased: () => inputService.sendButtonRelease('Y'), child: const Text('Y', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.yellow)))),
          Positioned(bottom: 0, left: 45, child: TouchButton(width: 50, height: 50, color: Colors.green, onPressed: () => inputService.sendButtonPress('A'), onReleased: () => inputService.sendButtonRelease('A'), child: const Text('A', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)))),
          Positioned(left: 0, top: 45, child: TouchButton(width: 50, height: 50, color: Colors.blue, onPressed: () => inputService.sendButtonPress('X'), onReleased: () => inputService.sendButtonRelease('X'), child: const Text('X', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue)))),
          Positioned(right: 0, top: 45, child: TouchButton(width: 50, height: 50, color: Colors.red, onPressed: () => inputService.sendButtonPress('B'), onReleased: () => inputService.sendButtonRelease('B'), child: const Text('B', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red)))),
        ],
      ),
    );
  }
}