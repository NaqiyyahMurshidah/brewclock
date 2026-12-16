import 'package:flutter/material.dart';

class SleepScoreCard extends StatelessWidget {
  final int score;
  final String quality;
  final String bedtime;
  final String wakeTime;
  final String duration;
  final bool isExpanded;
  final double stars; // 0 - 5, in half stars
  final String? predictedSleep; // e.g. "6h 57m" from the ML model

  const SleepScoreCard({
    super.key,
    required this.score,
    required this.quality,
    required this.bedtime,
    required this.wakeTime,
    required this.duration,
    required this.stars,
    this.predictedSleep,
    this.isExpanded = false,
  });

  // full star, half star or empty star for each of the 5 positions
  IconData _starIcon(int position) {
    if (stars >= position + 1) return Icons.star;
    if (stars >= position + 0.5) return Icons.star_half;
    return Icons.star_border;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF30261F),
        borderRadius: BorderRadius.circular(24),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          //title
          const Text(
            "Quality Score",
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          // score + icon
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "$score",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(width: 6),

                        const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: Text(
                            "/100",
                            style: TextStyle(color: Colors.grey, fontSize: 26),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Color(0xFF30261F),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(Icons.bed, color: Color(0xFFD8B17B), size: 32),
              ),
            ],
          ),

          //expanded mode
          if (isExpanded) ...[
            //star
            const SizedBox(height: 8),

            Row(
              children: [
                for (int i = 0; i < 5; i++)
                  Icon(_starIcon(i), color: const Color(0xFFD8B17B), size: 24),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              quality,
              style: const TextStyle(color: Colors.white70, fontSize: 18),
            ),

            if (predictedSleep != null) ...[
              const SizedBox(height: 4),
              Text(
                "Predicted sleep: $predictedSleep",
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ],

            const SizedBox(height: 28),

            Row(
              children: [
                Expanded(
                  child: _InfoBox(title: "BEDTIME", value: bedtime),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _InfoBox(title: "WAKE", value: wakeTime),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _InfoBox(title: "DURATION", value: duration),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String title;
  final String value;

  const _InfoBox({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      decoration: BoxDecoration(
        color: const Color(0xFF30261F),
        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),

          const SizedBox(height: 6),

          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
