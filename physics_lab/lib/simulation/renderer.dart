import 'package:flutter/material.dart';
import '../domain/experiment.dart';
import 'engine.dart';
class LabPainter extends CustomPainter {
  LabPainter(this.engine):super(repaint:engine);final Engine engine;
  static Rect viewport(Size s)=>applyBoxFit(BoxFit.contain,Engine.world,s).destination.centerRect(s);
  @override void paint(Canvas c,Size s){
    c.drawRect(Offset.zero&s,Paint()..color=const Color(0xff080d19));final rect=viewport(s);c.save();c.clipRect(rect);c.translate(rect.left,rect.top);c.scale(rect.width/800);
    final p=Paint();if(engine.params.grid){p.color=const Color(0xff18253b);p.strokeWidth=.65;for(int x=0;x<=800;x+=40)c.drawLine(Offset(x.toDouble(),0),Offset(x.toDouble(),600),p);for(int y=0;y<=600;y+=40)c.drawLine(Offset(0,y.toDouble()),Offset(800,y.toDouble()),p);}
    if(engine.lab==Lab.orbit){p.style=PaintingStyle.stroke;p.color=const Color(0xff24364e);for(int i=0;i<8;i++)c.drawCircle(engine.center,(55+i*29).toDouble(),p);p.style=PaintingStyle.fill;}
    for(final b in engine.particles){if(b.trail.length>1){final path=Path()..moveTo(b.trail.first.dx,b.trail.first.dy);for(final t in b.trail.skip(1))path.lineTo(t.dx,t.dy);p..color=b.color.withOpacity(.26)..style=PaintingStyle.stroke..strokeWidth=1.5;c.drawPath(path,p);p.style=PaintingStyle.fill;}
      if(b.fixed||engine.lab==Lab.fluid||engine.lab==Lab.blackHole){final r=b.radius*(b.fixed?3.2:3);p.shader=RadialGradient(colors:[b.color.withOpacity(.55),b.color.withOpacity(0)]).createShader(Rect.fromCircle(center:b.p,radius:r));c.drawCircle(b.p,r,p);p.shader=null;}
      p.color=b.fixed&&engine.lab==Lab.blackHole?Colors.black:b.color;c.drawCircle(b.p,b.radius,p);
    }
    for(final w in engine.wells){p..color=const Color(0xff55efba)..style=PaintingStyle.stroke..strokeWidth=2;c.drawCircle(w,12,p);c.drawLine(w-const Offset(6,0),w+const Offset(6,0),p);c.drawLine(w-const Offset(0,6),w+const Offset(0,6),p);}
    for(final w in engine.repellers){p..color=const Color(0xffff729b)..style=PaintingStyle.stroke;c.drawCircle(w,12,p);c.drawLine(w-const Offset(6,0),w+const Offset(6,0),p);}
    for(final pulse in engine.pulses){p..style=PaintingStyle.stroke..strokeWidth=3..color=const Color(0xffffbb77).withOpacity((1-pulse.age/1.4).clamp(0,1).toDouble());c.drawCircle(pulse.center,pulse.age*330,p);}
    c.restore();
  }
  @override bool shouldRepaint(covariant LabPainter oldDelegate)=>oldDelegate.engine!=engine;
}
extension on Size {Rect centerRect(Size parent)=>Rect.fromCenter(center:parent.center(Offset.zero),width:width,height:height);}
