// lib/widgets/shimmer_widgets.dart (NAYI FILE)

import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

// Yeh widget ek poori list ka shimmer effect dikhayega
class ShimmerList extends StatelessWidget {
  const ShimmerList({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.builder(
        itemCount: 6, // Aap ise change kar sakte hain
        itemBuilder: (context, index) {
          return const _ShimmerCardLayout();
        },
      ),
    );
  }
}

// Yeh ek single card ka layout hai jo shimmer karega
class _ShimmerCardLayout extends StatelessWidget {
  const _ShimmerCardLayout();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title ki jagah
            Container(
              width: double.infinity,
              height: 20.0,
              color: Colors.white,
            ),
            const SizedBox(height: 8.0),
            // Subtitle ki jagah
            Container(
              width: MediaQuery.of(context).size.width * 0.6,
              height: 14.0,
              color: Colors.white,
            ),
            const SizedBox(height: 4.0),
            // Doosri line ki jagah
            Container(
              width: MediaQuery.of(context).size.width * 0.4,
              height: 14.0,
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}