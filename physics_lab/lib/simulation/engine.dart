import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/experiment.dart';
class Particle {
  Particle(this.p,this.v,this.mass,this.color,{this.fixed=false});
  Offset p,v; double mass; Color color; bool fixed;
  final List<Offset> trail=[];
  double get radius=>math.sqrt(mass).clamp(1.5,22).toDouble();
}
class Pulse {
  Pulse(this.center); final Offset center; double age=0;
}
class Engine extends ChangeNotifier {
  Engine(this.lab){reset();}
  final Lab lab; final params=Parameters(); final random=math.Random(73);
  final particles=<Particle>[]; final pulses=<Pulse>[];
  final wells=<Offset>[]; final repellers=<Offset>[];
  static const world=Size(800,600); static const limit=650;
  bool paused=false; double elapsed=0; int captured=0; double accumulator=0;
  Offset get center=>const Offset(400,300);
  void add(Offset p,Offset v,double m,Color c,{bool fixed=false}){
    if(particles.length<limit)particles.add(Particle(p,v,m,c,fixed:fixed));
  }
  void reset(){particles.clear();pulses.clear();wells.clear();repellers.clear();elapsed=0;captured=0;accumulator=0;
    if(lab==Lab.orbit || lab==Lab.blackHole){
      add(center,Offset.zero,lab==Lab.orbit?350:480,lab.color,fixed:true);
      for(int i=0;i<(lab==Lab.orbit?8:320);i++){
        final r=(lab==Lab.orbit?55+i*29:35+random.nextDouble()*245).toDouble();
        final a=random.nextDouble()*math.pi*2; final d=Offset(math.cos(a),math.sin(a));
        final speed=math.sqrt(900*particles.first.mass/r)*(lab == Lab.blackHole ? 0.82 : 1.0);
        add(center+d*r,Offset(-d.dy,d.dx)*speed,lab==Lab.orbit?10+random.nextDouble()*20:2+random.nextDouble()*3,Color.lerp(lab.color,Colors.white,random.nextDouble()*.8)!);
      }
    }else if(lab!=Lab.custom){
      for(int i=0;i<(lab==Lab.fluid?460:lab==Lab.reaction?100:85);i++){
        final p=Offset(55+random.nextDouble()*690,65+random.nextDouble()*470);
        add(p,Offset(random.nextDouble()*50-25,random.nextDouble()*50-25),lab==Lab.fluid?2:6+random.nextDouble()*18,HSVColor.fromAHSV(1,((lab==Lab.fluid?i*1.8:150+i*2)%360).toDouble(),.65,1).toColor());
      }
    } notifyListeners();
  }
  void interact(Offset p,Brush brush){
    switch(brush){
      case Brush.matter:
        for(int i=0;i<(lab==Lab.fluid?9:lab==Lab.orbit?1:4);i++){
          final d=p-center; final v=lab==Lab.orbit && d.distance>1?Offset(-d.dy,d.dx)/d.distance*math.sqrt(315000/math.max(30,d.distance)):Offset(random.nextDouble()*100-50,random.nextDouble()*100-50);
          add(p+Offset(random.nextDouble()*12-6,random.nextDouble()*12-6),v,lab==Lab.fluid?2:12,HSVColor.fromAHSV(1,random.nextDouble()*360,.65,1).toColor());
        } break;
      case Brush.attract: if(wells.length<12)wells.add(p); break;
      case Brush.repel: if(repellers.length<12)repellers.add(p); break;
      case Brush.burst: if(pulses.length<30)pulses.add(Pulse(p)); break;
      case Brush.erase: particles.removeWhere((b)=>!b.fixed&&(b.p-p).distance<params.radius);wells.removeWhere((b)=>(b-p).distance<params.radius);repellers.removeWhere((b)=>(b-p).distance<params.radius);break;
    } notifyListeners();
  }
  void advance(double dt){if(paused)return;accumulator+=dt.clamp(0,.05).toDouble()*params.speed;const h=1/120;int steps=0;while(accumulator>=h&&steps<12){step(h);accumulator-=h;steps++;}notifyListeners();}
  void step(double dt){elapsed+=dt;
    for(final pulse in pulses){pulse.age+=dt;}
    for(final b in particles){if(b.fixed)continue;
      Offset a=Offset.zero;
      if(lab==Lab.gravity||lab==Lab.custom||lab==Lab.reaction)a=Offset(0,85*params.gravity);
      if(lab==Lab.orbit||lab==Lab.blackHole){for(final s in particles.where((x)=>x.fixed)){final d=s.p-b.p;final r=math.max(18.0,d.distance);a+=d/r*(900*s.mass*params.gravity/(r*r));}}
      if(lab==Lab.fluid){final d=b.p-center;a+=Offset(-d.dy,d.dx)*(.65*params.gravity)+Offset(math.sin(b.p.dy*.025+elapsed)*45,math.cos(b.p.dx*.025-elapsed)*45);}
      for(final w in wells){final d=w-b.p;final r=math.max(15.0,d.distance);a+=d/r*(1800000*params.gravity/(r*r+500));}
      for(final w in repellers){final d=b.p-w;final r=math.max(15.0,d.distance);a+=d/r*(2200000/(r*r+500));}
      for(final pulse in pulses){final d=b.p-pulse.center;final r=d.distance; if(r>1&&(r-pulse.age*330).abs()<28){a+=d/r*1800;}}
      b.v=(b.v+a*dt)*math.pow(params.damping,dt*60).toDouble();if(b.v.distance>700)b.v=b.v/b.v.distance*700;
      b.p+=b.v*dt;
      if(lab!=Lab.orbit&&lab!=Lab.blackHole){final x=b.p.dx.clamp(b.radius,800-b.radius).toDouble();final y=b.p.dy.clamp(b.radius,600-b.radius).toDouble();b.v=Offset(x!=b.p.dx?-b.v.dx*.83:b.v.dx,y!=b.p.dy?-b.v.dy*.83:b.v.dy);b.p=Offset(x,y);}
    }
    if(params.collisions&&lab!=Lab.fluid&&lab!=Lab.blackHole){
      for(int i=0;i<particles.length;i++){final a=particles[i];if(a.fixed)continue;for(int j=i+1;j<particles.length;j++){final b=particles[j];if(b.fixed)continue;final d=b.p-a.p;final r=d.distance;final min=a.radius+b.radius;if(r<min&&r>.001){final n=d/r;final overlap=(min-r)/2;a.p-=n*overlap;b.p+=n*overlap;final rel=b.v-a.v;final dot=rel.dx*n.dx+rel.dy*n.dy;if(dot<0){final impulse=-(1.8)*dot/(1/a.mass+1/b.mass);a.v-=n*(impulse/a.mass);b.v+=n*(impulse/b.mass);if(lab==Lab.reaction&&dot< -100&&pulses.length<18)pulses.add(Pulse((a.p+b.p)/2));}}}}
    }
    particles.removeWhere((b){if(b.fixed)return false;final hit=lab==Lab.blackHole&&(b.p-center).distance<19;if(hit)captured++;return hit||b.p.dx.abs()>2500||b.p.dy.abs()>2500;});
    pulses.removeWhere((p)=>p.age>1.4);
    if(params.trails){for(final b in particles){if(b.fixed)continue;if(b.trail.isEmpty||(b.p-b.trail.last).distance>3){b.trail.add(b.p);if(b.trail.length>18)b.trail.removeAt(0);}}}else{for(final b in particles){b.trail.clear();}}
  }
  double get energy=>particles.fold(0.0,(sum,b)=>sum+.5*b.mass*b.v.distanceSquared);
}
