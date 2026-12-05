import json
import os
import struct
import zlib

root = "Twin/Assets.xcassets"
icon_dir = f"{root}/AppIcon.appiconset"
os.makedirs(icon_dir, exist_ok=True)


def chunk(tag, data):
    body = tag + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)


size = 1024
row = b"\x00" + bytes([24, 28, 46]) * size
png = (
    b"\x89PNG\r\n\x1a\n"
    + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
    + chunk(b"IDAT", zlib.compress(row * size, 9))
    + chunk(b"IEND", b"")
)

with open(f"{icon_dir}/icon.png", "wb") as f:
    f.write(png)

with open(f"{icon_dir}/Contents.json", "w") as f:
    json.dump(
        {
            "images": [
                {"filename": "icon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}
            ],
            "info": {"author": "xcode", "version": 1},
        },
        f,
        indent=2,
    )

with open(f"{root}/Contents.json", "w") as f:
    json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)
