// Draws Art/Balloon.tga, a speech balloon: node tools/balloon.mjs [preview.png]
import fs from "node:fs";
import zlib from "node:zlib";

const SIZE = 128, FINE = 4;
const FILL = [37, 193, 96], RIM = [8, 60, 32];

/** Distance to the balloon's edge, below 0 inside: a disc with a tail to the lower left. */
function distance(x, y) {
    const disc = Math.hypot(x - 66, y - 60) - 54;
    // The tail: discs that shrink along a line to its tip.
    let tail = Infinity;
    for (let t = 0; t <= 1; t += 0.02) tail = Math.min(tail, Math.hypot(x - (38 - 26 * t), y - (90 + 28 * t)) - (22 * (1 - t) + 2));
    return Math.min(disc, tail);
}

const pixels = Buffer.alloc(SIZE * SIZE * 4);
for (let y = 0; y < SIZE; y++)
    for (let x = 0; x < SIZE; x++) {
        const sum = [0, 0, 0];
        let hits = 0;
        for (let i = 0; i < FINE * FINE; i++) {
            const d = distance(x + ((i % FINE) + 0.5) / FINE, y + (Math.floor(i / FINE) + 0.5) / FINE);
            if (d > 0) continue;
            hits++;
            const light = 1.12 - (0.3 * y) / SIZE;
            (d > -5 ? RIM : FILL.map((c) => Math.min(255, c * light))).forEach((c, k) => (sum[k] += c));
        }
        const at = (y * SIZE + x) * 4;
        const color = hits ? sum.map((c) => Math.round(c / hits)) : RIM;
        pixels.set([...color, Math.round((255 * hits) / (FINE * FINE))], at);
    }

const head = Buffer.alloc(18);
head[2] = 2;
head.writeUInt16LE(SIZE, 12);
head.writeUInt16LE(SIZE, 14);
head[16] = 32;
head[17] = 0x28;
const bgra = Buffer.from(pixels);
for (let i = 0; i < bgra.length; i += 4) [bgra[i], bgra[i + 2]] = [bgra[i + 2], bgra[i]];
fs.writeFileSync(new URL("../Art/Balloon.tga", import.meta.url), Buffer.concat([head, bgra]));

if (process.argv[2]) {
    const chunk = (type, data) => {
        const body = Buffer.concat([Buffer.from(type), data]);
        const out = Buffer.alloc(body.length + 8);
        out.writeUInt32BE(data.length);
        body.copy(out, 4);
        out.writeUInt32BE(zlib.crc32(body), body.length + 4);
        return out;
    };
    const ihdr = Buffer.alloc(13);
    ihdr.writeUInt32BE(SIZE);
    ihdr.writeUInt32BE(SIZE, 4);
    ihdr.set([8, 6], 8);
    const rows = Array.from({ length: SIZE }, (_, y) => Buffer.concat([Buffer.from([0]), pixels.subarray(y * SIZE * 4, (y + 1) * SIZE * 4)]));
    const magic = Buffer.from("89504e470d0a1a0a", "hex");
    const idat = zlib.deflateSync(Buffer.concat(rows));
    fs.writeFileSync(process.argv[2], Buffer.concat([magic, chunk("IHDR", ihdr), chunk("IDAT", idat), chunk("IEND", Buffer.alloc(0))]));
}
