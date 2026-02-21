import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F29),
      appBar: AppBar(
        title: const Text('GLOBAL LEADERBOARD', style: TextStyle(letterSpacing: 2)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('leaderboard')
            .orderBy('score', descending: true)
            .limit(10)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.cyanAccent));
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error loading scores: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No scores yet. Be the first!', style: TextStyle(color: Colors.white54, fontSize: 18)));
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final name = data['displayName'] ?? 'Unknown Pilot';
              final score = data['score'] ?? 0;
              final timestamp = data['timestamp'] as Timestamp?;
              
              String dateStr = '';
              if (timestamp != null) {
                dateStr = DateFormat('MMM d, yyyy').format(timestamp.toDate());
              }

              // Highlight top 3
              Color rankColor = Colors.white70;
              if (index == 0) rankColor = Colors.amber;
              if (index == 1) rankColor = Colors.grey.shade300;
              if (index == 2) rankColor = Colors.orange.shade300;

              return Card(
                color: Colors.white.withValues(alpha: 0.05),
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: index < 3 ? rankColor.withValues(alpha: 0.5) : Colors.transparent)
                ),
                child: ListTile(
                  leading: Text(
                    '#${index + 1}',
                    style: TextStyle(color: rankColor, fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    dateStr,
                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                  trailing: Text(
                    '$score',
                    style: const TextStyle(color: Colors.cyanAccent, fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
