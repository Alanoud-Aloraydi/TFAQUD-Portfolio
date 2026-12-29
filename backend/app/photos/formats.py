import zlib

from app.core.errors import ValidationFailed

MAX_PHOTO_BYTES = 4 * 1024 * 1024


MIN_SIDE, MAX_SIDE = 64, 2048

_PNG = b"\x89PNG\r\n\x1a\n"
_JPEG = b"\xff\xd8\xff"
_JPEG_END = b"\xff\xd9"
_JPEG_FRAMES = (0xC0, 0xC1, 0xC2)
_JPEG_PIXELS = 0xDA


def photo_type(data: bytes) -> str:
    """The type of a whole photo of the app or refuse it"""
    if 33 <= len(data) <= MAX_PHOTO_BYTES:
        if data.startswith(_JPEG) and _is_whole_jpeg(data):
            return "image/jpeg"
        # The app sent PNG before it sent JPEG
        if data.startswith(_PNG) and _is_whole_png(data):
            return "image/png"
    raise ValidationFailed(code="invalid_photo")


def _fits(width: int, height: int) -> bool:
    return (MIN_SIDE <= width <= MAX_SIDE
            and MIN_SIDE <= height <= MAX_SIDE)


def _is_whole_jpeg(data: bytes) -> bool:
    if not data.endswith(_JPEG_END):
        return False
    offset = 2
    while offset + 9 <= len(data) and data[offset] == 0xFF:
        marker = data[offset + 1]
        if marker in _JPEG_FRAMES:
            height = int.from_bytes(data[offset + 5:offset + 7], "big")
            width = int.from_bytes(data[offset + 7:offset + 9], "big")
            return _fits(width, height)
        length = int.from_bytes(data[offset + 2:offset + 4], "big")
        if marker == _JPEG_PIXELS or length < 2:
            return False
        offset += 2 + length
    return False


def _is_whole_png(data: bytes) -> bool:
    offset = 8
    width = height = channels = 0
    image_data = bytearray()
    saw_header = saw_end = False
    while offset + 12 <= len(data):
        length = int.from_bytes(data[offset:offset + 4], "big")
        end = offset + 12 + length
        if end > len(data):
            break
        kind = data[offset + 4:offset + 8]
        chunk = data[offset + 8:offset + 8 + length]
        checksum = int.from_bytes(data[end - 4:end], "big")
        if zlib.crc32(kind + chunk) != checksum:
            break
        if not saw_header:
            if kind != b"IHDR" or length != 13:
                break
            width = int.from_bytes(chunk[:4], "big")
            height = int.from_bytes(chunk[4:8], "big")
            if (not _fits(width, height)
                    or chunk[8] != 8 or chunk[9] not in (2, 6)
                    or chunk[10:] != b"\x00\x00\x00"):
                break
            channels = 3 if chunk[9] == 2 else 4
            saw_header = True
        elif kind == b"IDAT":
            image_data.extend(chunk)
        elif kind == b"IEND":
            saw_end = length == 0 and end == len(data)
            break
        elif kind[0] & 0x20 == 0:
            break
        offset = end

    if not saw_header or not saw_end or not image_data:
        return False
    expected = height * (1 + width * channels)
    try:
        decoder = zlib.decompressobj()
        pixels = decoder.decompress(image_data, expected + 1)
    except zlib.error:
        return False
    return (
        len(pixels) == expected and decoder.eof
        and not decoder.unused_data and not decoder.unconsumed_tail
        and all(pixels[row * (1 + width * channels)] <= 4
                for row in range(height))
    )
