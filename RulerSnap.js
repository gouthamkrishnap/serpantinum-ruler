.pragma library

var TOLERANCES = [4, 16, 48];

function parsePpm(d) {
    if (d.length < 11 || d[0] !== 80 || d[1] !== 54) return null;
    var pos = 2;
    var nums = [];
    while (nums.length < 3 && pos < d.length && pos < 64) {
        var c = d[pos];
        if (c === 35) {
            while (pos < d.length && d[pos] !== 10) pos++;
        } else if (c >= 48 && c <= 57) {
            var v = 0;
            while (pos < d.length && d[pos] >= 48 && d[pos] <= 57) v = v * 10 + d[pos++] - 48;
            nums.push(v);
        } else {
            pos++;
        }
    }
    if (nums.length < 3 || nums[2] !== 255) return null;
    var off = pos + 1;
    if (nums[0] < 1 || nums[1] < 1 || d.length < off + nums[0] * nums[1] * 3) return null;
    return { w: nums[0], h: nums[1], off: off };
}

function runEnd(d, base, step, count, index, dir, tol) {
    var last = dir > 0 ? count - 1 : 0;
    var inc = dir * step;
    var j = index;
    var a = base + j * step;
    while (j !== last) {
        var b = a + inc;
        var dr = d[a] - d[b];
        var dg = d[a + 1] - d[b + 1];
        var db = d[a + 2] - d[b + 2];
        if ((dr < 0 ? -dr : dr) + (dg < 0 ? -dg : dg) + (db < 0 ? -db : db) > tol) break;
        j += dir;
        a = b;
    }
    return dir > 0 ? j + 1 : j;
}

function measureAt(d, off, w, h, px, py, tol) {
    var rowBase = off + py * w * 3;
    var colBase = off + px * 3;
    var colStep = w * 3;
    return {
        l: runEnd(d, rowBase, 3, w, px, -1, tol),
        r: runEnd(d, rowBase, 3, w, px, 1, tol),
        t: runEnd(d, colBase, colStep, h, py, -1, tol),
        b: runEnd(d, colBase, colStep, h, py, 1, tol)
    };
}

function columnHasStep(d, off, w, x, y0, y1, tol) {
    var a = off + (y0 * w + x) * 3;
    var stride = w * 3;
    for (var y = y0; y < y1; y++, a += stride) {
        var dr = d[a] - d[a + 3];
        var dg = d[a + 1] - d[a + 4];
        var db = d[a + 2] - d[a + 5];
        if ((dr < 0 ? -dr : dr) + (dg < 0 ? -dg : dg) + (db < 0 ? -db : db) > tol) return true;
    }
    return false;
}

function rowHasStep(d, off, w, y, x0, x1, tol) {
    var a = off + (y * w + x0) * 3;
    var b = a + w * 3;
    for (var x = x0; x < x1; x++, a += 3, b += 3) {
        var dr = d[a] - d[b];
        var dg = d[a + 1] - d[b + 1];
        var db = d[a + 2] - d[b + 2];
        if ((dr < 0 ? -dr : dr) + (dg < 0 ? -dg : dg) + (db < 0 ? -db : db) > tol) return true;
    }
    return false;
}

function findColumn(d, off, w, y0, y1, from, to, dir, tol, deadline) {
    for (var x = from, n = 0; x !== to + dir; x += dir, n++) {
        if ((n & 15) === 15 && Date.now() > deadline) return -2;
        if (columnHasStep(d, off, w, x, y0, y1, tol)) return x;
    }
    return -1;
}

function findRow(d, off, w, x0, x1, from, to, dir, tol, deadline) {
    for (var y = from, n = 0; y !== to + dir; y += dir, n++) {
        if ((n & 15) === 15 && Date.now() > deadline) return -2;
        if (rowHasStep(d, off, w, y, x0, x1, tol)) return y;
    }
    return -1;
}

function axisRange(first, last, lo, hi) {
    if (first < 0) return [lo, hi];
    if (last > first) return [first + 1, last + 1];
    var edge = first + 1;
    return edge - lo < hi - edge ? [edge, hi] : [lo, edge];
}

function trim(d, off, w, h, x0, y0, x1, y1, tol, budgetMs) {
    var deadline = budgetMs > 0 ? Date.now() + budgetMs : Infinity;
    var cl = Math.max(x0 - 1, 0), cr = Math.min(x1, w - 1) - 1;
    var rt = Math.max(y0 - 1, 0), rb = Math.min(y1, h - 1) - 1;
    var l = cl <= cr ? findColumn(d, off, w, y0, y1, cl, cr, 1, tol, deadline) : -1;
    var r = l < 0 ? l : findColumn(d, off, w, y0, y1, cr, l, -1, tol, deadline);
    if (l === -2 || r === -2) return null;
    var t = rt <= rb ? findRow(d, off, w, x0, x1, rt, rb, 1, tol, deadline) : -1;
    var b = t < 0 ? t : findRow(d, off, w, x0, x1, rb, t, -1, tol, deadline);
    if (t === -2 || b === -2) return null;
    var x = axisRange(l, r, x0, x1);
    var y = axisRange(t, b, y0, y1);
    return { l: x[0], t: y[0], r: x[1], b: y[1] };
}

function toPixel(lx, ly, vw, vh, iw, ih) {
    var scale = Math.max(vw / Math.max(1, iw), vh / Math.max(1, ih));
    if (!(scale > 0)) scale = 1;
    var offX = (iw * scale - vw) / 2.0;
    var offY = (ih * scale - vh) / 2.0;
    return {
        x: Math.max(0, Math.min(iw - 1, Math.floor((lx + offX) / scale))),
        y: Math.max(0, Math.min(ih - 1, Math.floor((ly + offY) / scale))),
        scale: scale,
        offX: offX,
        offY: offY
    };
}

function formatLength(v) {
    return String(Math.round(v * 10) / 10);
}
