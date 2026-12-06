import 'package:flutter/material.dart';
import 'skill_ora_loader.dart';

/// Full-screen loading view rendering strictly the code-converted `loading.mp4`
/// animation on a pure white canvas (no Splashy mascot or extra containers).
class SkillOraLoadingScreen extends StatelessWidget {
  const SkillOraLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SkillOraLoader(size: 96),
        ),
      ),
    );
  }
}

/// Inline content loading indicator rendering only the `loading.mp4` code loader.
class SplashyContentLoader extends StatelessWidget {
  const SplashyContentLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SkillOraLoader(size: 56),
    );
  }
}
