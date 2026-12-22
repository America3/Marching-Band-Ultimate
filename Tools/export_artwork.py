"""Rebuild the public PNG reference sheets from local resources. Requires Pillow."""
import base64
import csv
import hashlib
import io
import json
from pathlib import Path
import re
import zlib

from PIL import Image

SOURCES = Path(__file__).resolve().parents[1] / "Sources"
ROOT = SOURCES / "inspirational assets"


def output(path, data):
    target = ROOT / path
    target.parent.mkdir(exist_ok=True, parents=True)
    target.write_bytes(data)


def png(path, image):
    # Do not composite, resize or quantize. Transparent RGB is part of the check.
    data = io.BytesIO()
    image.save(data, "PNG", compress_level=5)
    output(path, data.getvalue())
    with Image.open(ROOT / path) as check:
        assert check.size == image.size and check.convert("RGBA").tobytes() == image.tobytes(), path


def table(path, records):
    data = io.StringIO()
    csv.writer(data, delimiter="\t", lineterminator="\n").writerows(records)
    output(path, data.getvalue().encode())


def packed(file, length):
    source = (SOURCES / (file + ".swift")).read_text()
    block = source.split(f'unpack({length}, """', 1)[1].split('"""', 1)[0]
    data = zlib.decompress(base64.b64decode(block), -15)
    assert len(data) == length
    return data


def rows(file, length):
    return [line.split("\t") for line in packed(file, length).decode().splitlines()]


def slug(name):
    return re.sub(r'[^A-Za-z0-9.-]+', '-', name).strip('-')


def fields(teams):
    with (ROOT / "Fields/index.tsv").open() as reader:
        index = {int(r["id"]): r for r in csv.DictReader(reader, delimiter="\t")}
    extra = {500:"Neutral", 501:"High school", 502:"Byrnes", 503:"Playoff",
             504:"Music City Bowl", 505:"Rose Bowl"}
    seen = set()
    for bank in sorted(SOURCES.glob("Field*.npf")):
        lines = bank.read_bytes().splitlines()
        assert lines[0] == b"NativePass fields v1"
        for line in lines[1:]:
            key, encoded = line.split()
            i = int(key)
            assert i not in seen
            seen.add(i)
            im = Image.open(io.BytesIO(base64.b64decode(encoded, validate=True))).convert("RGBA")
            if i in index:
                row = index[i]
                assert im.size == (int(row["width"]), int(row["height"]))
                assert hashlib.sha256(im.tobytes()).hexdigest() == row["rgba_sha256"], row
                target = "Fields/" + row["file"]
            elif i in extra:
                target = "Fields/Shared/" + extra[i] + ".png"
            else:
                target = f"Logos/End zones/{i-1000}-{slug(teams[i-1000][1])}.png"
            png(target, im)
    assert len(index) == 484 and len(seen) == 628 and set(index).issubset(seen)


def sprites():
    geometry = json.loads((ROOT / "Atlases/frames.json").read_text())
    entries = geometry["entries"]
    pages = [Image.open(ROOT / f"Atlases/RetroBowl_texture_{i}.png").convert("RGBA") for i in range(4)]
    paths = {}
    for name, sprite in geometry["sprites"].items():
        for n, ref in enumerate(sprite["frames"]):
            assert ref not in paths
            paths[ref] = f"Sprites/{name}/{n:03}.png"
    assert len(paths) == 1324 and len(entries) == 1330
    for i, region in enumerate(entries):
        x, y, w, h = [region[k] for k in ("x", "y", "w", "h")]
        page = pages[region["tp"]]
        assert x+w <= page.width and y+h <= page.height
        assert (w, h) == (region["CropWidth"], region["CropHeight"])
        area = page.crop((x, y, x+w, y+h))
        frame = Image.new("RGBA", (region["ow"], region["oh"]))
        dx, dy = region["XOffset"], region["YOffset"]
        assert 0 <= dx <= frame.width-w and 0 <= dy <= frame.height-h
        frame.paste(area, (dx, dy))
        assert frame.crop((dx, dy, dx+w, dy+h)).tobytes() == area.tobytes()
        png(paths.get(i, f"Atlases/Other/{i}.png"), frame)
    for logo in (ROOT / "Logos/WebP").glob("*.webp"):
        png("Logos/Decoded/" + logo.stem + ".png", Image.open(logo).convert("RGBA"))


def interfaces():
    output("Type/PixelOperator8-Bold.ttf", packed("CollegeData", 12776))
    output("Interface/Cover.png", packed("CollegeData", 27301))
    output("Logos/College marks.png", packed("SchoolData", 156114))
    for key, data in json.loads(packed("FieldArt", 65669)).items():
        if key in ("PixelPurl.ttf", "ByteBounce.ttf"):
            assert (ROOT/"Type"/key).read_bytes() == base64.b64decode(data)
            continue
        assert re.fullmatch(r'[a-zA-Z0-9_-]+', key)
        output("Interface/Field/" + key + ".png", base64.b64decode(data))
    for name in ("Menus", "GameUI", "ProgramUI", "FieldScene"):
        src = (SOURCES / (name+".swift")).read_text()
        for key, data in re.findall(r'let (\w+) = UIImage\(data:Data\(base64Encoded:"([A-Za-z0-9+/=]+)"', src):
            output(f"Interface/{name}/{key}.png", base64.b64decode(data))


# The uniforms are palette swaps. Reproduce FieldArt's stand frame on its
# original transparent grid. These previews are not flattened source sprites.
def uniform_renderer():
    source = (SOURCES / "FieldArt.swift").read_text()
    rgb = json.loads(re.sub(r'0x[0-9a-f]+', lambda m: str(int(m[0], 16)),
                            source.split("let rgb: [Int] = ")[1].splitlines()[0]))
    strip = next(r for r in rows("FieldArt", 48666) if r[0] == "stand")
    assert strip[1:3] == ["16", "16"]
    pixels = base64.b64decode(strip[5])[:256]
    top = pixels.index(rgb.index(0xff0000))
    ox, oy = top % 16 - 1, top // 16
    def render(k):
        palette = {0xff0000:k[0], 0x9e9e9e:k[1], 0x800000:k[2], 0x8080ff:k[3],
                   0x808080:k[4], 0xff00ff:k[5], 0x000080:k[6], 0x00ff00:k[7],
                   0x008000:k[8], 0x007f00:k[8], 0x0000ff:0xb9885c, 0xffff00:0,
                   0x800080:((k[5] >> 1) & 0x7f7f7f) + ((k[5] >> 2) & 0x3f3f3f)}
        buf = bytearray()
        for i, code in enumerate(pixels):
            dx, dy = i % 16 - ox, i // 16 - oy
            key = rgb[code]
            if key in (0xff0000, 0x800000) and 0 <= dx < 5 and 0 <= dy < 5:
                key = 0x800000 if k[9] & (1 << (dy*5+dx)) else 0xff0000
            buf.extend(palette.get(key, key).to_bytes(3, "big"))
            buf.append(255 if code else 0)
        return Image.frombytes("RGBA", (16, 16), bytes(buf))
    return render


def uniforms(teams):
    render = uniform_renderer()
    header = ["id", "school", "variant", "x", "y", "helmet", "mask", "logo", "shirt",
              "sleeve", "pants", "stripe", "socks1", "socks2", "helmet_bits", "sheet"]
    college = [header]
    for key, *kits in rows("College", 192743):
        team = teams[int(key)]
        path = f"Uniforms/{team[4]}/{key}-{slug(team[1])}.png"
        sheet = Image.new("RGBA", (16*len(kits), 16))
        for j, kit in enumerate(kits):
            colors = [kit[k:k+6] for k in range(0, 54, 6)]
            idx = int(kit[61:63], 16)
            tag = ["home","away"][idx] if idx < 2 else f"alt{idx-1}"
            sheet.paste(render([int(c, 16) for c in colors + [kit[54:61]]]), (16*j, 0))
            college.append([key, team[1], tag, j*16, 0, *colors, kit[54:61], path])
        png(path, sheet)
    table("Uniforms/College-index.tsv", college)
    high = [header]
    schools = rows("SchoolData", 738590)
    cache = {}
    for start in range(0, len(schools), 256):
        page = schools[start:start+256]
        path = f"Uniforms/High school/{start//256+1:02}.png"
        sheet = Image.new("RGBA", (1024, 16*((len(page)+15)//16)))
        for j, (key, name, state, _, p, t, *_) in enumerate(page):
            w = "ffffff"
            for n, (helmet,shirt,logo,pants,stripe,socks) in enumerate(
                    [(p,p,t,t,p,p),(p,w,p,p,t,w),(t,t,p,p,t,t),(t,w,t,w,p,p)]):
                colors = (helmet,w,logo,shirt,logo,pants,stripe,socks,socks)
                if colors not in cache:
                    cache[colors] = render([int(c,16) for c in colors]+[64])
                x, y = (j%16)*64+n*16, (j//16)*16
                sheet.paste(cache[colors], (x, y))
                high.append([10000+int(key), name+" ("+state+")", n, x, y, *colors, "0000040", path])
        png(path, sheet)
    table("Uniforms/High-school-index.tsv", high)
    print(len(teams), "colleges,", len(college)-1, "kits,", len(high)-1, "high school variants")


def main():
    teams = {int(row[0]):row for row in rows("CollegeData", 89447)}
    fields(teams)
    sprites()
    interfaces()
    uniforms(teams)
    inventory = [["path","width","height","rgba_sha256"]]
    for path in sorted(ROOT.rglob("*.png")):
        with Image.open(path) as im:
            digest = hashlib.sha256(im.convert("RGBA").tobytes()).hexdigest()
            inventory.append([path.relative_to(ROOT).as_posix(),*im.size,digest])
    table("pixels.tsv", inventory)
    print(len(inventory)-1, "PNG images verified")


if __name__ == "__main__":
    main()
