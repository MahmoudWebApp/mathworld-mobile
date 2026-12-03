# Flutter quality
- Use existing Riverpod/state/repository patterns and canonical native widgets. Avoid duplicate API calls and unnecessary rebuilds; use select/const or repaint isolation when justified, not mechanically.
- Respect async lifecycle (mounted/dispose/cancellation), controller ownership, keys and navigation. Never blindly fix context-sync warnings or remove identity keys.
- Keep web/mobile feature contract and semantic states aligned; native layout, SafeArea, RTL, text scaling, light/dark and reduced motion; math readability and real Android acceptance.
- Remove unused imports confirmed by analyzer; distinguish direct/transitive packages, declared assets, native plugin registration and build-time tools. Verify pub lock and compatible SDK versions.
- Run relevant existing flutter analyze, tests, geometry and Android build workflows. Report baseline and new findings separately. PR debug builds are not signed release APKs; do not claim an APK exists until signed artifact verified after approved release.
