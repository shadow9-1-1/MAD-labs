import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
      ),
      home: const LaunchScreen(),
    );
  }
}

// 1. Custom page transition (Hero + PageRouteBuilder)
Route<void> buildDashboardRoute() {
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 500),
    reverseTransitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (context, animation, secondaryAnimation) =>
        const DashboardScreen(),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

// 2. Launch screen
class LaunchScreen extends StatelessWidget {
  const LaunchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lab 11 Animations')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Hero(
                tag: 'dashboard-hero',
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: Colors.deepPurple,
                  child: Icon(
                    Icons.bar_chart_rounded,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Animated Dashboard',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Count-up stats, interactive bars, swipe-to-dismiss tasks, and staggered transitions.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () =>
                    Navigator.of(context).push(buildDashboardRoute()),
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Open dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 3. Reusable custom animated component (TweenSequence + owns its controller)
class AnimatedLikeButton extends StatefulWidget {
  const AnimatedLikeButton({
    super.key,
    required this.liked,
    required this.onChanged,
  });

  final bool liked;
  final ValueChanged<bool> onChanged;

  @override
  State<AnimatedLikeButton> createState() => _AnimatedLikeButtonState();
}

class _AnimatedLikeButtonState extends State<AnimatedLikeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.4), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.4, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    _controller.forward(from: 0);
    widget.onChanged(!widget.liked);
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: IconButton(
        onPressed: _handleTap,
        tooltip: widget.liked ? 'Unlike' : 'Like',
        icon: Icon(
          widget.liked ? Icons.favorite : Icons.favorite_border,
          color: widget.liked ? Colors.red : Colors.grey,
        ),
      ),
    );
  }
}

// 4. Data models
class _StatItem {
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
}

class _BarData {
  const _BarData(this.label, this.value);

  final String label;
  final int value;
}

// 5. Animated Dashboard screen
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  static const List<_StatItem> _stats = [
    _StatItem(
      label: 'Steps',
      value: 8420,
      icon: Icons.directions_walk,
      color: Colors.deepPurple,
    ),
    _StatItem(
      label: 'Tasks Done',
      value: 18,
      icon: Icons.check_circle_outline,
      color: Colors.teal,
    ),
    _StatItem(
      label: 'Calories',
      value: 540,
      icon: Icons.local_fire_department,
      color: Colors.orange,
    ),
  ];

  static const List<_BarData> _bars = [
    _BarData('Mon', 45),
    _BarData('Tue', 80),
    _BarData('Wed', 60),
    _BarData('Thu', 95),
    _BarData('Fri', 70),
    _BarData('Sat', 100),
    _BarData('Sun', 55),
  ];

  late final AnimationController _entranceController;
  final List<bool> _likedStats = [false, false, false];
  final List<String> _tasks = [
    'Finish lab 11 animations',
    'Review TweenSequence',
    'Test swipe to undo',
    'Submit assignment',
  ];

  int _refreshCount = 0;
  bool _barsReady = false;
  int? _selectedBarIndex;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _barsReady = true);
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _refreshCount++;
      _barsReady = false;
      _selectedBarIndex = null;
    });
    _entranceController.forward(from: 0);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _barsReady = true);
    });
  }

  void _dismissTask(int index) {
    final removedTask = _tasks[index];
    setState(() => _tasks.removeAt(index));

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Dismissed "$removedTask"'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () {
              if (!mounted) return;
              setState(() {
                _tasks.insert(index.clamp(0, _tasks.length), removedTask);
              });
            },
          ),
        ),
      );
  }

  Widget _staggered({
    required double start,
    required double end,
    required Widget child,
  }) {
    final animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.18),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  Widget _buildStatCard(int index) {
    final stat = _stats[index];
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(stat.icon, color: stat.color),
                AnimatedLikeButton(
                  liked: _likedStats[index],
                  onChanged: (value) =>
                      setState(() => _likedStats[index] = value),
                ),
              ],
            ),
            const SizedBox(height: 4),
            TweenAnimationBuilder<int>(
              key: ValueKey('stat-$index-$_refreshCount'),
              tween: IntTween(begin: 0, end: stat.value),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOut,
              builder: (context, value, _) {
                return Text(
                  '$value',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                );
              },
            ),
            const SizedBox(height: 4),
            Text(
              stat.label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChartCard() {
    final selected =
        _selectedBarIndex != null ? _bars[_selectedBarIndex!] : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Weekly Activity',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  selected != null
                      ? '${selected.label}: ${selected.value}'
                      : 'Tap a bar',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: selected != null
                            ? Colors.deepPurple
                            : Colors.grey.shade600,
                        fontWeight: selected != null
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 160,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (var i = 0; i < _bars.length; i++)
                    GestureDetector(
                      key: ValueKey('bar-${_bars[i].label}'),
                      onTap: () => setState(() {
                        _selectedBarIndex = _selectedBarIndex == i ? null : i;
                      }),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeInOut,
                            width: 28,
                            height: _barsReady ? _bars[i].value * 1.2 : 0,
                            decoration: BoxDecoration(
                              color: _selectedBarIndex == i
                                  ? Colors.deepPurple
                                  : Colors.orange,
                              borderRadius: BorderRadius.circular(
                                _selectedBarIndex == i ? 12 : 6,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _bars[i].label,
                            style: TextStyle(
                              fontWeight: _selectedBarIndex == i
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tasks (swipe to dismiss)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_tasks.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: Text('All tasks completed')),
              )
            else
              for (var i = 0; i < _tasks.length; i++)
                Dismissible(
                  key: ValueKey(_tasks[i]),
                  background: Container(
                    color: Colors.green,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: const Icon(Icons.check, color: Colors.white),
                  ),
                  secondaryBackground: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => _dismissTask(i),
                  child: ListTile(
                    leading: const Icon(Icons.drag_indicator),
                    title: Text(_tasks[i]),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Hero(
              tag: 'dashboard-hero',
              child: CircleAvatar(
                radius: 14,
                backgroundColor: Colors.deepPurple,
                child: Icon(
                  Icons.bar_chart_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
            SizedBox(width: 10),
            Text('Dashboard'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              for (var i = 0; i < _stats.length; i++)
                Expanded(
                  child: _staggered(
                    start: i * 0.15,
                    end: 0.5 + i * 0.15,
                    child: _buildStatCard(i),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _staggered(
            start: 0.4,
            end: 0.9,
            child: _buildBarChartCard(),
          ),
          const SizedBox(height: 16),
          _staggered(
            start: 0.5,
            end: 1.0,
            child: _buildTaskCard(),
          ),
        ],
      ),
    );
  }
}
