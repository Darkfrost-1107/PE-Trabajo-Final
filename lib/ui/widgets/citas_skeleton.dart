import 'package:flutter/material.dart';

/// Placeholder con efecto shimmer que imita la lista de citas mientras se cargan.
class CitasSkeleton extends StatefulWidget {
  const CitasSkeleton({super.key, this.itemCount = 6});

  final int itemCount;

  @override
  State<CitasSkeleton> createState() => _CitasSkeletonState();
}

class _CitasSkeletonState extends State<CitasSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = scheme.outlineVariant.withValues(alpha: 0.35);
    final highlight = scheme.outlineVariant.withValues(alpha: 0.8);

    return Semantics(
      label: 'Cargando citas',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final color = Color.lerp(
              base,
              highlight,
              (0.5 - (t - 0.5).abs()) * 2,
            )!;
            return ListView.builder(
              key: const Key('citas_skeleton'),
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: widget.itemCount,
              itemBuilder: (context, _) => _SkeletonCard(color: color),
            );
          },
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.color});

  final Color color;

  Widget _bar(double widthFactor, double height) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bar(0.6, 16),
                  const SizedBox(height: 10),
                  _bar(0.4, 12),
                  const SizedBox(height: 8),
                  _bar(0.8, 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
