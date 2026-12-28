"""Single-player loopback benchmark. Never expose the test service."""
import asyncio
from fractions import Fraction
from pathlib import Path

import av
import numpy as np
from aiohttp import web, ClientSession


async def serve(request):
    if request.headers.get("Origin") != "http://127.0.0.1:19763" or request.host != "127.0.0.1:19763":
        raise web.HTTPForbidden()
    screen = web.WebSocketResponse(max_msg_size=64)
    await screen.prepare(request)
    codec = av.CodecContext.create("libx264", "w")
    codec.width, codec.height = 540, 960
    codec.time_base = Fraction(1, 60)
    codec.pix_fmt = "yuv420p"
    codec.options = dict(preset="ultrafast", tune="zerolatency", crf="17", profile="baseline", g="90")
    codec.thread_count = 2
    async with ClientSession() as session:
        async with session.ws_connect("http://127.0.0.1:19761") as game:
            async def controls():
                async for msg in screen:
                    if msg.data in ("0", "1", "2", "skill"):
                        await game.send_str(msg.data)
                await game.close()
            reader = asyncio.create_task(controls())
            try:
                n = 0
                async for message in game:
                    n += 1
                    pixels = np.frombuffer(message.data, np.uint8).reshape((960,540,3))
                    frame = av.VideoFrame.from_ndarray(pixels,format="rgb24")
                    frame.pts = n
                    for packet in codec.encode(frame):
                        await screen.send_bytes(bytes([int(packet.is_keyframe)])+bytes(packet))
                    await game.send_str(f"ack:{n}")
            finally:
                reader.cancel()
                await asyncio.gather(reader,return_exceptions=True)
    return screen


async def index(request):
    return web.FileResponse(Path(__file__).with_name("video.html"))


app = web.Application()
app.router.add_get("/", index)
app.router.add_get("/video", serve)
web.run_app(app,host="127.0.0.1",port=19763)
