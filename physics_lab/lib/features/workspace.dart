// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/experiment.dart';
import '../simulation/engine.dart';
import '../simulation/renderer.dart';

class Workspace extends StatefulWidget {
  const Workspace({
    super.key,
    required this.lab,
    required this.preferences,
    this.preset,
  });
  final Lab lab;
  final SharedPreferences preferences;
  final Map<String, dynamic>? preset;
  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace>
    with SingleTickerProviderStateMixin {
  late final Engine engine;
  late final Ticker ticker;
  Duration last = Duration.zero;
  Brush brush = Brush.matter;
  Offset? previous;
  int lastStats = 0;
  @override
  void initState() {
    super.initState();
    engine = Engine(widget.lab);
    final preset = widget.preset;
    if (preset != null) {
      engine.params.load(Map<String, dynamic>.from(preset['params'] as Map));
      engine.particles.clear();
      for (final raw in (preset['particles'] as List? ?? [])) {
        final a = raw as List;
        engine.add(
          Offset((a[0] as num).toDouble(), (a[1] as num).toDouble()),
          Offset((a[2] as num).toDouble(), (a[3] as num).toDouble()),
          (a[4] as num).toDouble(),
          Color(a[5] as int),
          fixed: a[6] as bool,
        );
      }
      for (final raw in (preset['wells'] as List? ?? [])) {
        engine.wells.add(
          Offset((raw[0] as num).toDouble(), (raw[1] as num).toDouble()),
        );
      }
      for (final raw in (preset['repellers'] as List? ?? [])) {
        engine.repellers.add(
          Offset((raw[0] as num).toDouble(), (raw[1] as num).toDouble()),
        );
      }
    }
    ticker = createTicker((now) {
      final dt = (now - last).inMicroseconds / 1e6;
      last = now;
      engine.advance(dt);
      if (now.inMilliseconds - lastStats > 180 && mounted) {
        lastStats = now.inMilliseconds;
        setState(() {});
      }
    })..start();
  }

  @override
  void dispose() {
    ticker.dispose();
    engine.dispose();
    super.dispose();
  }

  Future<void> save() async {
    String name = widget.lab.title;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save experiment'),
        content: TextFormField(
          initialValue: name,
          onChanged: (s) => name = s,
          decoration: const InputDecoration(labelText: 'Experiment name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, name.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;
    final list =
        jsonDecode(widget.preferences.getString('experiments') ?? '[]') as List;
    list.insert(0, {
      'name': result,
      'lab': widget.lab.index,
      'params': engine.params.toJson(),
      'particles': engine.particles
          .map(
            (b) => [
              b.p.dx,
              b.p.dy,
              b.v.dx,
              b.v.dy,
              b.mass,
              b.color.value,
              b.fixed,
            ],
          )
          .toList(),
      'wells': engine.wells.map((p) => [p.dx, p.dy]).toList(),
      'repellers': engine.repellers.map((p) => [p.dx, p.dy]).toList(),
    });
    if (list.length > 30) list.removeLast();
    final ok = await widget.preferences.setString(
      'experiments',
      jsonEncode(list),
    );
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Experiment saved' : 'Could not save experiment'),
        ),
      );
  }

  void touch(Offset local, Size size, {bool drag = false}) {
    final r = LabPainter.viewport(size);
    if (!r.contains(local)) return;
    final p = (local - r.topLeft) / (r.width / 800);
    if (drag &&
        (brush == Brush.attract ||
            brush == Brush.repel ||
            brush == Brush.burst))
      return;
    if (drag && previous != null && (p - previous!).distance < 12) return;
    previous = p;
    engine.interact(p, brush);
  }

  Widget canvas() => LayoutBuilder(
    builder: (context, b) => ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => touch(d.localPosition, b.biggest),
        onPanStart: (d) {
          previous = null;
          touch(d.localPosition, b.biggest);
        },
        onPanUpdate: (d) => touch(d.localPosition, b.biggest, drag: true),
        onPanEnd: (_) => previous = null,
        child: CustomPaint(painter: LabPainter(engine), size: b.biggest),
      ),
    ),
  );
  Widget slider(
    String title,
    double value,
    double min,
    double max,
    ValueChanged<double> change,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text(title),
          const Spacer(),
          Text(
            value.toStringAsFixed(2),
            style: TextStyle(color: widget.lab.color),
          ),
        ],
      ),
      Slider(
        value: value,
        min: min,
        max: max,
        onChanged: (v) {
          setState(() => change(v));
          engine.notifyListeners();
        },
      ),
    ],
  );
  Widget controls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'FIELD CONTROLS',
        style: TextStyle(letterSpacing: 2, color: Colors.white54, fontSize: 11),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 7,
        runSpacing: 7,
        children: Brush.values
            .map(
              (v) => ChoiceChip(
                label: Text(v.name),
                selected: brush == v,
                onSelected: (_) => setState(() => brush = v),
              ),
            )
            .toList(),
      ),
      const SizedBox(height: 10),
      Text(
        brush == Brush.matter
            ? 'Tap or drag to add matter.'
            : brush == Brush.erase
            ? 'Drag to remove particles and fields.'
            : 'Tap to place a force or shockwave.',
        style: const TextStyle(color: Colors.white60, fontSize: 12),
      ),
      const Divider(height: 26),
      slider(
        'Gravity',
        engine.params.gravity,
        0,
        3,
        (v) => engine.params.gravity = v,
      ),
      slider(
        'Time scale',
        engine.params.speed,
        .25,
        2,
        (v) => engine.params.speed = v,
      ),
      slider(
        'Velocity retention',
        engine.params.damping,
        .9,
        1,
        (v) => engine.params.damping = v,
      ),
      slider(
        'Eraser radius',
        engine.params.radius,
        20,
        150,
        (v) => engine.params.radius = v,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Motion trails'),
        value: engine.params.trails,
        onChanged: (v) => setState(() => engine.params.trails = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Collisions'),
        subtitle: const Text('Rigid particles only'),
        value: engine.params.collisions,
        onChanged: (v) => setState(() => engine.params.collisions = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Grid overlay'),
        value: engine.params.grid,
        onChanged: (v) {
          setState(() => engine.params.grid = v);
          engine.notifyListeners();
        },
      ),
      const Divider(),
      Text(
        'Simulation units • simplified 2D model',
        style: TextStyle(color: widget.lab.color, fontSize: 12),
      ),
    ],
  );
  Widget stats() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      stat('PARTICLES', '${engine.particles.length}'),
      stat('TIME', '${engine.elapsed.toStringAsFixed(1)} s'),
      stat('KINETIC E', '${(engine.energy / 1000).toStringAsFixed(1)}k'),
      if (widget.lab == Lab.blackHole) stat('CAPTURED', '${engine.captured}'),
    ],
  );
  Widget stat(String title, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xff142034),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 9,
            color: Colors.white54,
            letterSpacing: 1,
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );
  Widget toolbar() => Wrap(
    spacing: 8,
    runSpacing: 6,
    children: [
      FilledButton.icon(
        onPressed: () => setState(() => engine.paused = !engine.paused),
        icon: Icon(engine.paused ? Icons.play_arrow : Icons.pause),
        label: Text(engine.paused ? 'Resume' : 'Pause'),
      ),
      OutlinedButton.icon(
        onPressed: () {
          engine.step(1 / 60);
          engine.notifyListeners();
          setState(() {});
        },
        icon: const Icon(Icons.skip_next),
        label: const Text('Step'),
      ),
      OutlinedButton.icon(
        onPressed: () {
          engine.reset();
          setState(() {});
        },
        icon: const Icon(Icons.restart_alt),
        label: const Text('Reset'),
      ),
      OutlinedButton.icon(
        onPressed: () {
          engine.particles.removeWhere((p) => !p.fixed);
          engine.wells.clear();
          engine.repellers.clear();
          engine.pulses.clear();
          engine.notifyListeners();
          setState(() {});
        },
        icon: const Icon(Icons.delete_sweep_outlined),
        label: const Text('Clear'),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.lab.title),
      actions: [
        IconButton(
          onPressed: save,
          tooltip: 'Save experiment',
          icon: const Icon(Icons.bookmark_add_outlined),
        ),
      ],
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, b) {
          final wide = b.maxWidth > 850;
          final scene = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.lab.tag,
                style: TextStyle(
                  color: widget.lab.color,
                  letterSpacing: 2,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 8),
              stats(),
              const SizedBox(height: 12),
              if (wide)
                Expanded(child: canvas())
              else
                AspectRatio(aspectRatio: 4 / 3, child: canvas()),
              const SizedBox(height: 12),
              toolbar(),
            ],
          );
          return wide
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: scene),
                      const SizedBox(width: 20),
                      SizedBox(
                        width: 300,
                        child: SingleChildScrollView(child: controls()),
                      ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [scene, const SizedBox(height: 25), controls()],
                );
        },
      ),
    ),
  );
}
