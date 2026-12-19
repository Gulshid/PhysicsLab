import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/home.dart';
class PhysicsLabApp extends StatelessWidget {
  const PhysicsLabApp({super.key,required this.preferences});final SharedPreferences preferences;
  @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false,title:'PhysicsLab',theme:ThemeData(useMaterial3:true,brightness:Brightness.dark,scaffoldBackgroundColor:const Color(0xff090e19),colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xff70e4d6),brightness:Brightness.dark),cardColor:const Color(0xff121c2d),fontFamily:'Roboto'),home:Splash(preferences:preferences));
}
class Splash extends StatefulWidget {const Splash({super.key,required this.preferences});final SharedPreferences preferences;@override State<Splash> createState()=>_SplashState();}
class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final AnimationController animation=AnimationController(vsync:this,duration:const Duration(milliseconds:1800))..forward();
  @override void initState(){super.initState();Future.delayed(const Duration(milliseconds:2100),(){if(mounted)Navigator.of(context).pushReplacement(PageRouteBuilder(pageBuilder:(_,__,___)=>Home(preferences:widget.preferences),transitionsBuilder:(_,a,__,child)=>FadeTransition(opacity:a,child:child)));});}
  @override void dispose(){animation.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(body:Center(child:FadeTransition(opacity:CurvedAnimation(parent:animation,curve:Curves.easeOut),child:Column(mainAxisSize:MainAxisSize.min,children:[RotationTransition(turns:Tween<double>(begin:-.3,end:0).animate(animation),child:Container(padding:const EdgeInsets.all(25),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:const Color(0xff70e4d6)),boxShadow:[BoxShadow(color:const Color(0xff70e4d6).withOpacity(.2),blurRadius:65)]),child:const Icon(Icons.blur_circular,size:82,color:Color(0xff70e4d6)))),const SizedBox(height:28),const Text('PhysicsLab',style:TextStyle(fontSize:38,fontWeight:FontWeight.w800,letterSpacing:-1.5)),const Text('A UNIVERSE IN YOUR HANDS',style:TextStyle(letterSpacing:3,fontSize:10,color:Colors.white54)),const SizedBox(height:40),const SizedBox(width:100,child:LinearProgressIndicator(minHeight:2))]))));
}
