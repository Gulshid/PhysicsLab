import 'package:flutter/material.dart';
enum Lab { orbit, blackHole, gravity, fluid, reaction, custom }
extension LabInfo on Lab {
  String get title => ['Orbital systems','Black hole','Gravity field','Fluid dynamics','Chain reaction','Custom sandbox'][index];
  String get subtitle => ['Build miniature solar systems','Explore extreme attraction','Manipulate forces and collisions','Paint moving particle currents','Trigger cascading shockwaves','Build your own experiment'][index];
  String get tag => ['CELESTIAL','SINGULARITY','MECHANICS','FLOW FIELD','ENERGY','OPEN LAB'][index];
  Color get color => [const Color(0xff72aaff),const Color(0xffd29aff),const Color(0xff54e5bd),const Color(0xff49d9ff),const Color(0xffffaa69),const Color(0xfff6db83)][index];
  IconData get icon => [Icons.public,Icons.blur_circular,Icons.scatter_plot,Icons.waves,Icons.bolt,Icons.science_outlined][index];
}
enum Brush { matter, attract, repel, burst, erase }
class Parameters {
  double gravity=1, damping=.995, speed=1, radius=60;
  bool trails=true, collisions=true, grid=true;
  Map<String,dynamic> toJson()=>{'gravity':gravity,'damping':damping,'speed':speed,'radius':radius,'trails':trails,'collisions':collisions,'grid':grid};
  void load(Map<String,dynamic> m){
    gravity=((m['gravity'] as num?)?.toDouble()??1).clamp(0,3).toDouble();
    damping=((m['damping'] as num?)?.toDouble()??.995).clamp(.9,1).toDouble();
    speed=((m['speed'] as num?)?.toDouble()??1).clamp(.25,2).toDouble();
    radius=((m['radius'] as num?)?.toDouble()??60).clamp(20,150).toDouble();
    trails=m['trails'] as bool? ?? true; collisions=m['collisions'] as bool? ?? true; grid=m['grid'] as bool? ?? true;
  }
}
