// note display width/height are incorrect on wayland when monitors are offset
mp.add_key_binding(null, 'autofit-snap', function () {
  var w = mp.get_property_number('dwidth');
  var h = mp.get_property_number('dheight');
  var dw = mp.get_property_number('display-width');
  var dh = mp.get_property_number('display-height');
  if (!w || !h || !dw || !dh) return;

  var maxW = dw * 0.99;
  var maxH = dh * 0.9;
  var minW = 480;
  var minH = 270;

  var scale = Math.min(maxW / w, maxH / h);
  if (w * scale < minW && h * scale < minH) {
    scale = Math.max(minW / w, minH / h);
  }

  mp.set_property_number('window-scale', scale * 0.999);
  mp.set_property_number('window-scale', scale);
});
