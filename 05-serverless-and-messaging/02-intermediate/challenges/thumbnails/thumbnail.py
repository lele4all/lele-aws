"""Make a small copy of a PNG image with the standard library only. You do not need to change this file.

It reads PNG images with 8 bits per channel that are not interlaced, which is what most programs write. A real service
would use a library such as Pillow, which has compiled parts: AWS Emulator 1.0.1358 cannot import those.
"""

import struct
import zlib

SIGNATURE = b"\x89PNG\r\n\x1a\n"
CHANNELS = {0: 1, 2: 3, 4: 2, 6: 4}  # color type -> bytes per pixel


def chunks(png: bytes):
    position = len(SIGNATURE)
    while position < len(png):
        length, kind = struct.unpack_from(">I4s", png, position)
        yield kind, png[position + 8 : position + 8 + length]
        position += length + 12


def read_rows(data: bytes, height: int, stride: int, pixel: int) -> list[bytearray]:
    """Undo the filter that PNG applies to each row."""
    rows, previous = [], bytearray(stride)
    for y in range(height):
        start = y * (stride + 1)
        kind, row = data[start], bytearray(data[start + 1 : start + 1 + stride])
        for x in range(stride):
            left = row[x - pixel] if x >= pixel else 0
            up = previous[x]
            corner = previous[x - pixel] if x >= pixel else 0
            if kind == 1:
                row[x] = (row[x] + left) & 255
            elif kind == 2:
                row[x] = (row[x] + up) & 255
            elif kind == 3:
                row[x] = (row[x] + (left + up) // 2) & 255
            elif kind == 4:
                guess = left + up - corner
                nearest = min((abs(guess - left), 0, left), (abs(guess - up), 1, up), (abs(guess - corner), 2, corner))
                row[x] = (row[x] + nearest[2]) & 255
        rows.append(row)
        previous = row
    return rows


def make_thumbnail(png: bytes, longest_side: int = 128) -> bytes:
    """Return a PNG whose longer side has at most longest_side pixels, with the same proportions."""
    if not png.startswith(SIGNATURE):
        raise ValueError("not a PNG image")
    parts = list(chunks(png))
    width, height, depth, color, _, _, interlace = struct.unpack(">IIBBBBB", dict(parts)[b"IHDR"])
    if depth != 8 or color not in CHANNELS or interlace:
        raise ValueError("only PNG images with 8 bits per channel and without interlacing are supported")
    pixel = CHANNELS[color]
    data = zlib.decompress(b"".join(body for kind, body in parts if kind == b"IDAT"))
    rows = read_rows(data, height, width * pixel, pixel)

    scale = max(width, height, longest_side) / longest_side
    new_width, new_height = max(1, int(width / scale)), max(1, int(height / scale))
    small = bytearray()
    for y in range(new_height):
        row = rows[int(y * height / new_height)]
        small.append(0)  # no filter
        for x in range(new_width):
            start = int(x * width / new_width) * pixel
            small += row[start : start + pixel]

    def chunk(kind: bytes, body: bytes) -> bytes:
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

    header = struct.pack(">IIBBBBB", new_width, new_height, 8, color, 0, 0, 0)
    return SIGNATURE + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(bytes(small))) + chunk(b"IEND", b"")
