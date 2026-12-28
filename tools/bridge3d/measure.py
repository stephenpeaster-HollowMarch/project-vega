"""Offline loopback load test. Only use in a dedicated staging project."""
import asyncio
import json
import os
from pathlib import Path
from fractions import Fraction
import signal
import subprocess
import sys
import tempfile
import time

import av
import numpy as np
from aiohttp import ClientSession, web

HERE = Path(__file__).resolve().parent
ORIGIN = "http://127.0.0.1:19763"


def summary(values):
    if not len(values):
        return None
    return {str(p): round(float(np.percentile(values, p)), 2) for p in (50, 95, 99)}


def quality(folder, references):
    decoder = av.CodecContext.create("h264", "r")
    scores = []
    with (folder / "packets").open("rb") as video:
        for n in range(1, max(references) + 1):
            size = int.from_bytes(video.read(4), "little")
            decoded = decoder.decode(av.Packet(video.read(size)))
            if n not in references:
                continue
            original = np.fromfile(folder / str(n), dtype=np.uint8).reshape(960, 540, 3)
            delta = decoded[0].to_ndarray(format="rgb24").astype(np.float32) - original
            scores.append(10 * np.log10(255**2 / np.mean(delta**2)))
    return dict(samples=len(scores), median_db=round(float(np.median(scores)), 2),
                min_db=round(float(min(scores)), 2))


async def run(folder, stage, seconds, mbps, rtt, optimized, preset):
    codec = av.CodecContext.create("libx264", "w")
    codec.width, codec.height = 540, 960
    codec.time_base = Fraction(1, 60)
    codec.pix_fmt = "yuv420p"
    codec.options = dict(preset=preset, tune="zerolatency", crf="17", profile="baseline", g="90")
    codec.thread_count = 2
    packets = asyncio.Queue()
    refs = set()
    counters = dict(skipped=0, max_backlog_ms=0)
    half = rtt / 2000

    async def serve(request):
        if request.headers.get("Origin") != ORIGIN or request.host != ORIGIN[7:]:
            raise web.HTTPForbidden()
        screen = web.WebSocketResponse(max_msg_size=64)
        await screen.prepare(request)
        async with ClientSession() as session:
            async with session.ws_connect("http://127.0.0.1:19761") as game:
                async def controls():
                    async for msg in screen:
                        if msg.data in ("0", "1", "2", "skill"):
                            await asyncio.sleep(half)
                            await game.send_str(msg.data)
                    await game.close()

                async def deliver():
                    while True:
                        deadline, data = await packets.get()
                        await asyncio.sleep(max(0, deadline - time.monotonic()))
                        await screen.send_bytes(data)

                tasks = [asyncio.create_task(f()) for f in (controls, deliver)]
                try:
                    free = 0
                    n = 0
                    wire_bytes = 0
                    with (folder / "packets").open("wb") as video:
                        async for incoming, msg in enumerate_async(game):
                            now = time.monotonic()
                            delay = max(0, free - now)
                            counters["max_backlog_ms"] = max(counters["max_backlog_ms"], round(delay*1000))
                            if delay > (.045 if optimized else 1.5):
                                # Never drop a predicted frame after encoding.
                                counters["skipped"] += 1
                            else:
                                n += 1
                                rgb = np.frombuffer(msg.data, np.uint8).reshape((960, 540, 3))
                                frame = av.VideoFrame.from_ndarray(rgb, format="rgb24")
                                frame.pts = n
                                packet, = codec.encode(frame)
                                data = bytes(packet)
                                video.write(len(data).to_bytes(4, "little"))
                                video.write(data)
                                if n % 20 == 5:
                                    refs.add(n)
                                    (folder / str(n)).write_bytes(msg.data)
                                free = max(free, time.monotonic()) + (len(data)+1)*8/(mbps*1e6)
                                # A synthetic reliable-stream recovery stall per 128 KiB.
                                if rtt >= 80 and (wire_bytes+len(data))//131072 > wire_bytes//131072:
                                    free += rtt/1000
                                wire_bytes += len(data)
                                packets.put_nowait((free + half, bytes([int(packet.is_keyframe)])+data))
                            await game.send_str(f"ack:{incoming}")
                finally:
                    for task in tasks:
                        task.cancel()
                    await asyncio.gather(*tasks, return_exceptions=True)
        return screen

    async def index(request):
        return web.FileResponse(HERE / "video.html")

    app = web.Application()
    app.router.add_get("/", index)
    app.router.add_get("/video", serve)
    runner = web.AppRunner(app, shutdown_timeout=2)
    await runner.setup()
    await web.TCPSite(runner, "127.0.0.1", 19763).start()
    args = ["xvfb-run", "-a", "godot", "--path", str(stage), "--audio-driver", "Dummy",
            "--disable-vsync", "--resolution", "540x960", "--max-fps", "60",
            "-s", "stage/stream.gd", "--", "--raw"]
    if optimized:
        args.append("--optimized")
    else:
        args.append("--baseline")
    game = subprocess.Popen(args, start_new_session=True, stdout=sys.stderr)
    try:
        await asyncio.sleep(2)
        if game.poll() is not None:
            raise RuntimeError("Godot did not start")
        node = await asyncio.create_subprocess_exec("node", str(HERE / "measure.cjs"), str(seconds),
                                                    stdout=asyncio.subprocess.PIPE)
        raw, _ = await asyncio.wait_for(node.communicate(), seconds + 35)
        if node.returncode:
            raise RuntimeError("browser failed")
        result = json.loads(raw)
    finally:
        await runner.cleanup()
        try:
            game.wait(timeout=2)
        except subprocess.TimeoutExpired:
            os.killpg(game.pid, signal.SIGTERM)
        game.wait(timeout=6)
    if not result["matched"] or min(result["matched"]) < rtt:
        raise ValueError("Lane transition not reliably detected")
    return dict(preset=preset, optimized=optimized, cap_mbps=mbps, rtt_ms=rtt,
                frames=len(result["frames"]), elapsed_ms=round(result["elapsed"]),
                fps=round(len(result["frames"])*1000/result["elapsed"], 2),
                intervals_ms=summary(np.diff(result["frames"])),
                input_ms=summary(result["matched"]), responses=len(result["matched"]),
                missed_windows=result["misses"], pending=result["pending"],
                payload_mbps=round(result["bytes"]*.008/result["elapsed"], 3),
                psnr=quality(folder, refs), **counters)


async def enumerate_async(stream):
    n = 0
    async for item in stream:
        n += 1
        yield n, item


if __name__ == "__main__":
    stage = Path(sys.argv[1]).resolve()
    seconds = int(sys.argv[2])
    assert 3 <= seconds <= 60 and (stage / "stage/sustained.gd").exists()
    profiles = [(8, 30), (2, 80)]
    encoder_only = "--encoder-only" in sys.argv[3:]
    for cap, rtt in profiles:
        for optimized, preset in ([(True,"veryfast")] if encoder_only else [(False,"ultrafast"),(True,"ultrafast")]):
            with tempfile.TemporaryDirectory() as tmp:
                print(json.dumps(asyncio.run(run(Path(tmp),stage,seconds,cap,rtt,optimized,preset))),flush=True)
