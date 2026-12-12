import 'package:flutter/material.dart';

class IptvApp extends StatelessWidget {
  const IptvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'iptv',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Text('iptv'),
        ),
      ),
    );
  }
}
