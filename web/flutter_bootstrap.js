{{flutter_js}}
{{flutter_build_config}}

// Use the software CanvasKit backend on localhost to avoid WebGL shader
// compilation failures that can leave the page blank on some laptops.
// Production/hosted builds keep normal GPU rendering.
const isLocalDev =
  location.hostname === 'localhost' || location.hostname === '127.0.0.1';

_flutter.loader.load({
  config: isLocalDev ? { canvasKitForceCpuOnly: true } : {},
});
