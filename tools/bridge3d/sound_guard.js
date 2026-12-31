 // Clean sound (Stephen, December 31: static, stutter, breaking up). Everything goes through one limiter,
 // because the browser cuts whatever is louder than full: a busy fight reached 1.7. And the sound card
 // gets a little more in advance, so a busy moment leaves no hole.
 (() => {
  const Plain = window.AudioContext || window.webkitAudioContext;
  if (!Plain) return;
  const join = AudioNode.prototype.connect;
  const doors = new WeakMap();
  const door = (ctx) => {
   if (doors.has(ctx)) return doors.get(ctx);
   const hold = ctx.createDynamicsCompressor(), out = ctx.createGain();
   const level = -4, ratio = 20;
   hold.threshold.value = level; hold.knee.value = 0; hold.ratio.value = ratio; hold.attack.value = 0.002; hold.release.value = 0.16;
   // The node makes itself louder by this much (Web Audio, "makeup gain"). Taken back: quiet sound stays as it is.
   out.gain.value = Math.pow(Math.pow(10, level * (1 - 1 / ratio) / 20), 0.6);
   join.call(hold, out); join.call(out, ctx.destination);
   doors.set(ctx, hold);
   return hold;
  };
  AudioNode.prototype.connect = function (to, ...rest) {
   if (to instanceof AudioDestinationNode) { join.call(this, door(this.context), ...rest); return to; }
   return join.call(this, to, ...rest);
  };
  window.AudioContext = class extends Plain { constructor(wish) { super({ ...wish, latencyHint: 0.045 }); window.belleSound = this; } };
 })();
