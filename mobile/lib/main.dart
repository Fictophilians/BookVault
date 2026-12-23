import "package:flutter/material.dart";

import "theme.dart";

void main() {
  runApp(const BookVaultApp());
}

class BookVaultApp extends StatelessWidget {
  const BookVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "BookVault",
      debugShowCheckedModeBanner: false,
      theme: buildBookVaultTheme(),
      home: const Scaffold(
        body: Center(child: Text("BookVault")),
      ),
    );
  }
}
