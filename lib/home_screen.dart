import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:intl/intl.dart';
import 'camera_screen.dart';
import 'history_service.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const HomeScreen({super.key, required this.cameras});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _scans = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final scans = await HistoryService.getScans();
    setState(() {
      _scans = scans;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(
            largeTitle: Text("Fenit", style: TextStyle(color: Colors.white)),
            backgroundColor: Colors.black,
            border: null,
          ),
          
          if (_scans.isEmpty)
            SliverFillRemaining(
              child: _buildEmptyState(),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final scan = _scans[index];
                  final date = DateTime.parse(scan['timestamp']);
                  final formattedDate = DateFormat('MMM d, h:mm a').format(date);

                  return Dismissible(
                    key: Key(scan['timestamp']),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Colors.red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(CupertinoIcons.delete, color: Colors.white),
                    ),
                    onDismissed: (direction) async {
                      // Note: Persistence deletion logic can be added later
                      setState(() {
                        _scans.removeAt(index);
                      });
                    },
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: scan['imagePath'] != null && File(scan['imagePath']).existsSync()
                                ? Image.file(File(scan['imagePath']), width: 50, height: 50, fit: BoxFit.cover)
                                : Container(
                                    width: 50,
                                    height: 50,
                                    color: Colors.grey[900],
                                    child: const Icon(CupertinoIcons.square_grid_2x2, color: Colors.white54),
                                  ),
                          ),
                          title: Text(
                            "Chess Position",
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            formattedDate,
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          trailing: const Icon(CupertinoIcons.chevron_right, color: Colors.grey),
                          onTap: () {
                             Navigator.push(
                                context,
                                CupertinoPageRoute(
                                  builder: (context) => ResultScreen(
                                    imagePath: scan['imagePath'],
                                    apiResult: {'fen': scan['fen'], 'best_move': 'Review'},
                                  ),
                                ),
                              );
                          },
                        ),
                        Divider(color: Colors.grey[900], height: 1, indent: 86),
                      ],
                    ),
                  );
                },
                childCount: _scans.length,
              ),
            ),

            // Add padding at the bottom so list isn't hidden by button
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: CupertinoButton(
            color: const Color(0xFF0A84FF),
            borderRadius: BorderRadius.circular(14),
            pressedOpacity: 0.8,
            onPressed: () async {
              HapticFeedback.mediumImpact();
              await Navigator.of(context).push(
                CupertinoPageRoute(
                  fullscreenDialog: true,
                  builder: (context) => CameraScreen(cameras: widget.cameras),
                ),
              );
              _loadHistory(); // Reload history when returning
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.camera_viewfinder, color: Colors.white),
                SizedBox(width: 8),
                Text("Scan Position", style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
     return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF1C1C1E),
            border: Border.all(color: Colors.white10),
          ),
          child: const Icon(CupertinoIcons.square_grid_2x2, size: 60, color: Colors.white24),
        ),
        const SizedBox(height: 20),
        const Text(
          "No Recent Scans",
          style: TextStyle(color: Colors.white54, fontSize: 16),
        ),
      ],
    );
  }
}
