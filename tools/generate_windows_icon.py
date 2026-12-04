"""Create a small original 32x32 Pixel Art Windows ICO without external packages."""

from __future__ import annotations

import os
import struct

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets")
SIZE = 32


def main() -> None:
    canvas = [[(37, 75, 59, 255) for _ in range(SIZE)] for _ in range(SIZE)]

    def rect(x: int, y: int, width: int, height: int, color: tuple[int, int, int, int]) -> None:
        for py in range(max(0, y), min(SIZE, y + height)):
            for px in range(max(0, x), min(SIZE, x + width)):
                canvas[py][px] = color

    gold = (243, 207, 104, 255)
    dark_green = (47, 100, 68, 255)
    leaf_green = (71, 124, 74, 255)
    wood = (112, 69, 47, 255)
    skin = (240, 189, 131, 255)
    tunic = (188, 113, 65, 255)
    boots = (73, 53, 45, 255)
    ink = (53, 43, 44, 255)

    rect(22, 3, 6, 6, gold)
    rect(3, 13, 8, 12, dark_green)
    rect(1, 17, 12, 8, leaf_green)
    rect(6, 23, 3, 8, wood)
    rect(20, 14, 8, 11, dark_green)
    rect(18, 18, 12, 7, leaf_green)
    rect(23, 23, 3, 8, wood)
    rect(13, 12, 7, 14, tunic)
    rect(12, 15, 9, 9, (211, 145, 84, 255))
    rect(14, 9, 5, 5, skin)
    rect(15, 10, 1, 1, ink)
    rect(18, 10, 1, 1, ink)
    rect(12, 25, 5, 3, boots)
    rect(18, 25, 5, 3, boots)
    rect(0, 30, 32, 2, (140, 175, 86, 255))

    xor_bitmap = bytearray()
    for row in reversed(canvas):
        for red, green, blue, alpha in row:
            xor_bitmap.extend((blue, green, red, alpha))
    and_mask = bytes(4 * SIZE)
    dib_header = struct.pack(
        "<IiiHHIIiiII",
        40, SIZE, SIZE * 2, 1, 32, 0, len(xor_bitmap), 0, 0, 0, 0,
    )
    image = dib_header + xor_bitmap + and_mask
    directory = struct.pack("<HHH", 0, 1, 1)
    entry = struct.pack("<BBBBHHII", SIZE, SIZE, 0, 0, 1, 32, len(image), 22)
    output = os.path.abspath(os.path.join(ROOT, "icon.ico"))
    with open(output, "wb") as icon_file:
        icon_file.write(directory + entry + image)
    print(output)


if __name__ == "__main__":
    main()
