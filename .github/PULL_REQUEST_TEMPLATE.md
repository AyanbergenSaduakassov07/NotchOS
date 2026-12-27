## Summary

<!-- Describe what this PR changes and why. -->

## Type of Change

- [ ] Bug fix
- [ ] New feature
- [ ] Performance / memory optimization
- [ ] Design / Liquid Glass polish
- [ ] Documentation

## Verification

- [ ] `xcodebuild -project DynamicIsland.xcodeproj -scheme DynamicIsland -configuration Debug build` succeeds
- [ ] Unit tests pass (`DynamicIslandTests`)
- [ ] Respects `MotionTokens` (Reduce Motion) and `AtollGlass` fallback on macOS 14–15
- [ ] No new polling `Timer`s without tolerance / display-sync justification
