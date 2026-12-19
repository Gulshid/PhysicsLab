import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physics_lab/domain/experiment.dart';
import 'package:physics_lab/simulation/engine.dart';
void main(){
  test('custom sandbox supports spawning and erasing',(){final e=Engine(Lab.custom);expect(e.particles,isEmpty);e.interact(const Offset(100,100),Brush.matter);expect(e.particles.length,4);e.interact(const Offset(100,100),Brush.erase);expect(e.particles,isEmpty);e.dispose();});
  test('gravity accelerates matter downward',(){final e=Engine(Lab.custom);e.add(const Offset(400,100),Offset.zero,10,Colors.white);e.step(1/60);expect(e.particles.first.v.dy,greaterThan(0));e.dispose();});
  test('pause freezes time',(){final e=Engine(Lab.orbit);e.paused=true;e.advance(.03);expect(e.elapsed,0);e.dispose();});
  test('particle cap is enforced',(){final e=Engine(Lab.custom);for(int i=0;i<800;i++)e.add(Offset.zero,Offset.zero,2,Colors.white);expect(e.particles.length,Engine.limit);e.dispose();});
  test('black hole captures nearby particle',(){final e=Engine(Lab.blackHole);e.particles.removeWhere((p)=>!p.fixed);e.add(e.center+const Offset(1,0),Offset.zero,2,Colors.white);e.step(1/120);expect(e.captured,1);e.dispose();});
}
