"""
Procedural 3D model generator for PRIMEDIC HeartSave 6 (AED S) in Arma 3 MLOD P3D format.
Clean quad-ring + center-fan topology around the handle hole (zero ear-clipping holes!).
"""
import json
import math
import os
import struct
from collections import deque
import numpy as np
from PIL import Image, ImageDraw

SCRATCH = r"C:\Users\minai\.gemini\antigravity\brain\54f7965a-b5b5-4bab-8f93-d7e59d316c8f\scratch"
OUT_P3D = r"aeds_src\addons\main\models\aeds.p3d"

TEX_PATH = "aeds\\addons\\main\\models\\aeds_co.paa"
MAT_PATH = "aeds\\addons\\main\\models\\aeds.rvmat"

# Physical dimensions in meters (Arma 3: X=right, Y=up, Z=forward)
PHYS_W = 0.290
PHYS_H = 0.262
HALF_Z_BODY = 0.044
CHAMFER_Z = 0.032


def trace_contour(mask_bool, start_xy):
    """Moore-neighbor boundary trace on 2D boolean mask."""
    h, w = mask_bool.shape
    dirs = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    x0, y0 = start_xy
    contour = [(x0, y0)]
    cx, cy = x0, y0
    back_dir = 4
    for _ in range(30000):
        found = False
        start_d = (back_dir + 1) % 8
        for k in range(8):
            d = (start_d + k) % 8
            nx, ny = cx + dirs[d][0], cy + dirs[d][1]
            if 0 <= nx < w and 0 <= ny < h and mask_bool[ny, nx]:
                cx, cy = nx, ny
                back_dir = (d + 4) % 8
                if (cx, cy) == (x0, y0) and len(contour) > 10:
                    return np.array(contour, dtype=np.float64)
                contour.append((cx, cy))
                found = True
                break
        if not found:
            break
    return np.array(contour, dtype=np.float64)


def resample_closed(poly, n_pts):
    pts = np.vstack([poly, poly[0:1]])
    diffs = np.diff(pts, axis=0)
    seg_lens = np.hypot(diffs[:, 0], diffs[:, 1])
    cum = np.concatenate([[0.0], np.cumsum(seg_lens)])
    total = cum[-1]
    targets = np.linspace(0.0, total, n_pts, endpoint=False)
    out = np.zeros((n_pts, 2), dtype=np.float64)
    for i, t in enumerate(targets):
        idx = min(max(int(np.searchsorted(cum, t, side="right") - 1), 0), len(seg_lens) - 1)
        denom = seg_lens[idx] if seg_lens[idx] > 1e-9 else 1.0
        frac = (t - cum[idx]) / denom
        out[i] = pts[idx] * (1.0 - frac) + pts[idx + 1] * frac
    sm = out.copy()
    for i in range(n_pts):
        sm[i] = 0.2 * out[(i - 1) % n_pts] + 0.6 * out[i] + 0.2 * out[(i + 1) % n_pts]
    return sm


def signed_area(pts):
    x, y = pts[:, 0], pts[:, 1]
    return 0.5 * np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y)


def extract_contours():
    rgba = Image.open(os.path.join(SCRATCH, "aeds_body_rgba.png")).convert("RGBA")
    alpha = np.array(rgba)[:, :, 3]
    mask = alpha > 128

    h, w = mask.shape
    cx = w // 2
    outer_start = None
    for y in range(h):
        if mask[y, cx]:
            outer_start = (cx, y)
            break
    outer_px = trace_contour(mask, outer_start)

    # Flood fill background from image borders; any remaining ~mask in upper half is handle cutout
    inv = ~mask
    bg = np.zeros_like(inv)
    dq = deque()
    for x in range(w):
        if inv[0, x]: bg[0, x] = True; dq.append((x, 0))
        if inv[h - 1, x]: bg[h - 1, x] = True; dq.append((x, h - 1))
    for y in range(h):
        if inv[y, 0]: bg[y, 0] = True; dq.append((0, y))
        if inv[y, w - 1]: bg[y, w - 1] = True; dq.append((w - 1, y))
    while dq:
        x, y = dq.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and inv[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                dq.append((nx, ny))

    hole_mask = inv & (~bg)
    ys, xs = np.where(hole_mask)
    # Pick topmost pixel of handle hole (largest component)
    min_i = int(np.argmin(ys))
    hole_start = (int(xs[min_i]), int(ys[min_i]))
    hole_px = trace_contour(hole_mask, hole_start)

    outer_rs = resample_closed(outer_px, 72)
    hole_rs = resample_closed(hole_px, 48)
    return outer_rs, hole_rs


def ray_polygon_hit(origin, direction, poly):
    """Find closest forward intersection of ray (origin + t*direction, t>0) with closed polygon."""
    best_t = None
    best_pt = None
    ox, oy = origin
    dx, dy = direction
    n = len(poly)
    for i in range(n):
        a = poly[i]
        b = poly[(i + 1) % n]
        sx, sy = b[0] - a[0], b[1] - a[1]
        denom = dx * sy - dy * sx
        if abs(denom) < 1e-11:
            continue
        qpx, qpy = a[0] - ox, a[1] - oy
        t = (qpx * sy - qpy * sx) / denom
        u = (qpx * dy - qpy * dx) / denom
        if t > 1e-6 and -1e-6 <= u <= 1.0 + 1e-6:
            if best_t is None or t < best_t:
                best_t = t
                best_pt = origin + t * direction
    return best_pt


def build_aeds_model():
    with open(os.path.join(SCRATCH, "aeds_uv_info.json"), "r") as f:
        uv_info = json.load(f)
    ox = uv_info["ox"]
    oy = uv_info["oy"]
    scale = uv_info["scale"]
    bx0, by0, bx1, by1 = uv_info["bbox"]
    bw = float(bx1 - bx0)
    bh = float(by1 - by0)

    outer_px, hole_px = extract_contours()

    # Save debug contour preview
    dbg = Image.open(os.path.join(SCRATCH, "aeds_body_rgba.png")).convert("RGBA")
    dd = ImageDraw.Draw(dbg)
    for i in range(len(outer_px)):
        j = (i + 1) % len(outer_px)
        dd.line([tuple(outer_px[i]), tuple(outer_px[j])], fill=(0, 255, 0, 255), width=3)
    for i in range(len(hole_px)):
        j = (i + 1) % len(hole_px)
        dd.line([tuple(hole_px[i]), tuple(hole_px[j])], fill=(0, 180, 255, 255), width=3)
    dbg.save(os.path.join(SCRATCH, "debug_contours.png"))

    def px_to_3d(p):
        x = ((p[0] - bx0) / bw - 0.5) * PHYS_W
        y = (1.0 - (p[1] - by0) / bh) * PHYS_H
        return np.array([x, y], dtype=np.float64)

    def xy_to_front_uv(x, y):
        px_x = bx0 + (x / PHYS_W + 0.5) * bw
        px_y = by0 + (1.0 - y / PHYS_H) * bh
        u = (ox + (px_x - bx0) * scale) / 1024.0
        v = (oy + (px_y - by0) * scale) / 1024.0
        return (float(u), float(v))

    def xy_to_back_uv(x, y):
        # Back cover orange + sticker in bottom-right quarter (u: 0.76..0.99, v: 0.52..0.98)
        nx = 1.0 - (x / PHYS_W + 0.5)  # mirror horizontally for rear view
        ny = 1.0 - (y / PHYS_H)
        u = 0.76 + nx * 0.23
        v = 0.52 + ny * 0.46
        return (float(u), float(v))

    RUBBER_UV = (0.87, 0.25)

    outer_2d = np.array([px_to_3d(p) for p in outer_px])
    hole_2d = np.array([px_to_3d(p) for p in hole_px])

    # Force both rings strictly CCW in +X/+Y
    if signed_area(outer_2d) < 0:
        outer_2d = outer_2d[::-1].copy()
    if signed_area(hole_2d) < 0:
        hole_2d = hole_2d[::-1].copy()

    # Chamfered face rings
    body_center = np.array([0.0, PHYS_H * 0.46])
    outer_face_2d = body_center + (outer_2d - body_center) * 0.968

    hole_center = np.mean(hole_2d, axis=0)
    hole_face_2d = hole_center + (hole_2d - hole_center) * 1.08

    # Polar angular sampling from hole_center!
    # Check star-shapedness: both outer_face_2d and hole_face_2d are star-shaped around hole_center?
    # Let's verify: hole_center is at ~(0, 0.215). Every ray from hole_center hits hole_face_2d once AND outer_face_2d once!
    # Wait: what about the concave bottom curve of outer_face_2d? Even concave bottom curve has a single radial hit from (0, 0.215)!
    N_SEG = 72
    angles = np.linspace(0.0, 2.0 * math.pi, N_SEG, endpoint=False)
    ring_in = []
    ring_mid = []
    ring_out = []
    for ang in angles:
        d = np.array([math.cos(ang), math.sin(ang)], dtype=np.float64)
        p_in = ray_polygon_hit(hole_center, d, hole_face_2d)
        p_out = ray_polygon_hit(hole_center, d, outer_face_2d)
        if p_in is None:
            p_in = hole_face_2d[0]
        if p_out is None:
            p_out = outer_face_2d[0]
        ring_in.append(p_in)
        ring_out.append(p_out)
        # Add intermediate ring 45% of the way for smooth Z/lighting
        ring_mid.append(p_in * 0.45 + p_out * 0.55)

    ring_in = np.array(ring_in)
    ring_mid = np.array(ring_mid)
    ring_out = np.array(ring_out)

    points = []
    uv_faces = []

    def add_pt(x, y, z):
        points.append((float(x), float(y), float(z)))
        return len(points) - 1

    def add_oriented_tri(i0, i1, i2, desired_n, uv0, uv1, uv2, tex=TEX_PATH, mat=MAT_PATH):
        p0, p1, p2 = np.array(points[i0]), np.array(points[i1]), np.array(points[i2])
        fn = np.cross(p1 - p0, p2 - p0)
        ln = np.linalg.norm(fn)
        if ln < 1e-10:
            return
        if np.dot(fn, desired_n) < 0:
            i1, i2 = i2, i1
            uv1, uv2 = uv2, uv1
        uv_faces.append(((i0, i1, i2), (uv0, uv1, uv2), tex, mat))

    def add_oriented_quad(i0, i1, i2, i3, desired_n, uv0, uv1, uv2, uv3, tex=TEX_PATH, mat=MAT_PATH):
        add_oriented_tri(i0, i1, i2, desired_n, uv0, uv1, uv2, tex, mat)
        add_oriented_tri(i0, i2, i3, desired_n, uv0, uv2, uv3, tex, mat)

    ZF = -HALF_Z_BODY
    ZB = +HALF_Z_BODY
    ZFC = -CHAMFER_Z
    ZBC = +CHAMFER_Z
    NZ_FRONT = np.array([0.0, 0.0, -1.0])
    NZ_BACK = np.array([0.0, 0.0, +1.0])

    # 1. Front face (2 concentric quad rings around handle hole -> 100% clean, zero holes!)
    f_in  = [add_pt(p[0], p[1], ZF) for p in ring_in]
    f_mid = [add_pt(p[0], p[1], ZF) for p in ring_mid]
    f_out = [add_pt(p[0], p[1], ZF) for p in ring_out]
    f_in_uv  = [xy_to_front_uv(p[0], p[1]) for p in ring_in]
    f_mid_uv = [xy_to_front_uv(p[0], p[1]) for p in ring_mid]
    f_out_uv = [xy_to_front_uv(p[0], p[1]) for p in ring_out]

    for i in range(N_SEG):
        j = (i + 1) % N_SEG
        add_oriented_quad(f_in[i], f_mid[i], f_mid[j], f_in[j], NZ_FRONT,
                          f_in_uv[i], f_mid_uv[i], f_mid_uv[j], f_in_uv[j])
        add_oriented_quad(f_mid[i], f_out[i], f_out[j], f_mid[j], NZ_FRONT,
                          f_mid_uv[i], f_out_uv[i], f_out_uv[j], f_mid_uv[j])

    # 2. Back face
    b_in  = [add_pt(p[0], p[1], ZB) for p in ring_in]
    b_mid = [add_pt(p[0], p[1], ZB) for p in ring_mid]
    b_out = [add_pt(p[0], p[1], ZB) for p in ring_out]
    b_in_uv  = [xy_to_back_uv(p[0], p[1]) for p in ring_in]
    b_mid_uv = [xy_to_back_uv(p[0], p[1]) for p in ring_mid]
    b_out_uv = [xy_to_back_uv(p[0], p[1]) for p in ring_out]

    for i in range(N_SEG):
        j = (i + 1) % N_SEG
        add_oriented_quad(b_in[i], b_mid[i], b_mid[j], b_in[j], NZ_BACK,
                          b_in_uv[i], b_mid_uv[i], b_mid_uv[j], b_in_uv[j])
        add_oriented_quad(b_mid[i], b_out[i], b_out[j], b_mid[j], NZ_BACK,
                          b_mid_uv[i], b_out_uv[i], b_out_uv[j], b_mid_uv[j])

    # 3. Outer rubber bumper side wall + chamfer (using matching N_SEG angular outer points!)
    ring_outer_edge = np.array([ray_polygon_hit(hole_center, np.array([math.cos(a), math.sin(a)]), outer_2d) for a in angles])
    o_fcham = [add_pt(p[0], p[1], ZFC) for p in ring_outer_edge]
    o_bcham = [add_pt(p[0], p[1], ZBC) for p in ring_outer_edge]

    for i in range(N_SEG):
        j = (i + 1) % N_SEG
        mid_xy = 0.5 * (ring_outer_edge[i] + ring_outer_edge[j])
        out_dir = mid_xy - body_center
        n_side = np.array([out_dir[0], out_dir[1], 0.0])
        n_fcham = np.array([out_dir[0], out_dir[1], -0.4])
        n_bcham = np.array([out_dir[0], out_dir[1], +0.4])
        add_oriented_quad(f_out[i], f_out[j], o_fcham[j], o_fcham[i], n_fcham, RUBBER_UV, RUBBER_UV, RUBBER_UV, RUBBER_UV)
        add_oriented_quad(o_fcham[i], o_fcham[j], o_bcham[j], o_bcham[i], n_side, RUBBER_UV, RUBBER_UV, RUBBER_UV, RUBBER_UV)
        add_oriented_quad(o_bcham[i], o_bcham[j], b_out[j], b_out[i], n_bcham, RUBBER_UV, RUBBER_UV, RUBBER_UV, RUBBER_UV)

    # 4. Inner handle cutout wall + chamfer (normal points inward toward hole_center!)
    ring_hole_edge = np.array([ray_polygon_hit(hole_center, np.array([math.cos(a), math.sin(a)]), hole_2d) for a in angles])
    h_fcham = [add_pt(p[0], p[1], ZFC) for p in ring_hole_edge]
    h_bcham = [add_pt(p[0], p[1], ZBC) for p in ring_hole_edge]

    for i in range(N_SEG):
        j = (i + 1) % N_SEG
        mid_xy = 0.5 * (ring_hole_edge[i] + ring_hole_edge[j])
        in_dir = hole_center - mid_xy
        n_side = np.array([in_dir[0], in_dir[1], 0.0])
        n_fcham = np.array([in_dir[0], in_dir[1], -0.4])
        n_bcham = np.array([in_dir[0], in_dir[1], +0.4])
        add_oriented_quad(f_in[i], f_in[j], h_fcham[j], h_fcham[i], n_fcham, RUBBER_UV, RUBBER_UV, RUBBER_UV, RUBBER_UV)
        add_oriented_quad(h_fcham[i], h_fcham[j], h_bcham[j], h_bcham[i], n_side, RUBBER_UV, RUBBER_UV, RUBBER_UV, RUBBER_UV)
        add_oriented_quad(h_bcham[i], h_bcham[j], b_in[j], b_in[i], n_bcham, RUBBER_UV, RUBBER_UV, RUBBER_UV, RUBBER_UV)

    # 5. 3D raised details on front (-Z)
    def add_3d_box_on_front(px0, py0, px1, py1, depth=0.004, side_uv=RUBBER_UV):
        p00 = px_to_3d((px0, py0)); p10 = px_to_3d((px1, py0))
        p11 = px_to_3d((px1, py1)); p01 = px_to_3d((px0, py1))
        u00 = xy_to_front_uv(*p00); u10 = xy_to_front_uv(*p10)
        u11 = xy_to_front_uv(*p11); u01 = xy_to_front_uv(*p01)
        z0 = ZF + 0.001
        z1 = ZF - depth
        b0 = add_pt(p00[0], p00[1], z0); b1 = add_pt(p10[0], p10[1], z0)
        b2 = add_pt(p11[0], p11[1], z0); b3 = add_pt(p01[0], p01[1], z0)
        t0 = add_pt(p00[0], p00[1], z1); t1 = add_pt(p10[0], p10[1], z1)
        t2 = add_pt(p11[0], p11[1], z1); t3 = add_pt(p01[0], p01[1], z1)
        add_oriented_quad(t0, t1, t2, t3, NZ_FRONT, u00, u10, u11, u01)
        add_oriented_quad(b0, b1, t1, t0, np.array([0, 1, 0]), side_uv, side_uv, side_uv, side_uv)
        add_oriented_quad(b1, b2, t2, t1, np.array([1, 0, 0]), side_uv, side_uv, side_uv, side_uv)
        add_oriented_quad(b2, b3, t3, t2, np.array([0, -1, 0]), side_uv, side_uv, side_uv, side_uv)
        add_oriented_quad(b3, b0, t0, t3, np.array([-1, 0, 0]), side_uv, side_uv, side_uv, side_uv)

    # Raised 3D Shock button
    cx_s, cy_s, rad_s = 492.0, 653.0, 56.0
    n_seg = 16
    z0_s, z1_s = ZF + 0.001, ZF - 0.005
    cp_3d = px_to_3d((cx_s, cy_s))
    c_top = add_pt(cp_3d[0], cp_3d[1], z1_s)
    c_uv = xy_to_front_uv(cp_3d[0], cp_3d[1])
    ring_b, ring_t, ring_uv = [], [], []
    for k in range(n_seg):
        ang = 2.0 * math.pi * k / n_seg
        pxk = cx_s + rad_s * math.cos(ang)
        pyk = cy_s - rad_s * math.sin(ang)
        p3 = px_to_3d((pxk, pyk))
        ring_b.append(add_pt(p3[0], p3[1], z0_s))
        ring_t.append(add_pt(p3[0], p3[1], z1_s))
        ring_uv.append(xy_to_front_uv(p3[0], p3[1]))
    for k in range(n_seg):
        kn = (k + 1) % n_seg
        add_oriented_tri(c_top, ring_t[k], ring_t[kn], NZ_FRONT, c_uv, ring_uv[k], ring_uv[kn])
        p_mid = 0.5 * (np.array(points[ring_b[k]][:2]) + np.array(points[ring_b[kn]][:2]))
        out_n = np.array([p_mid[0] - cp_3d[0], p_mid[1] - cp_3d[1], 0.0])
        add_oriented_quad(ring_b[k], ring_b[kn], ring_t[kn], ring_t[k], out_n, RUBBER_UV, RUBBER_UV, RUBBER_UV, RUBBER_UV)

    # Raised EKG plug on bottom-left
    add_3d_box_on_front(122, 578, 222, 622, depth=0.007, side_uv=(0.20, 0.48))
    # Raised speaker grille block on right
    add_3d_box_on_front(745, 465, 865, 565, depth=0.003, side_uv=(0.56, 0.38))

    return points, uv_faces, ring_outer_edge


def compute_face_normal(p0, p1, p2):
    n = np.cross(p1 - p0, p2 - p0)
    ln = np.linalg.norm(n)
    return n / ln if ln > 1e-12 else np.array([0.0, 1.0, 0.0])


def pack_lod(points, normals, faces, taggs, resolution):
    out = bytearray()
    out += b"P3DM"
    out += struct.pack("<IIIIII", 28, 256, len(points), len(normals), len(faces), 0)
    for x, y, z in points:
        out += struct.pack("<fffI", x, y, z, 0)
    for nx, ny, nz in normals:
        out += struct.pack("<fff", nx, ny, nz)
    for verts, tex, mat in faces:
        nv = len(verts)
        out += struct.pack("<I", nv)
        for j in range(4):
            if j < nv:
                pi, ni, u, v = verts[j]
                out += struct.pack("<IIff", pi, ni, u, v)
            else:
                out += struct.pack("<IIff", 0, 0, 0.0, 0.0)
        out += struct.pack("<I", 0)
        out += tex.encode("ascii") + b"\x00"
        out += mat.encode("ascii") + b"\x00"
    out += b"TAGG"
    for name, payload in taggs:
        out += struct.pack("<B", 1)
        out += name.encode("ascii") + b"\x00"
        out += struct.pack("<I", len(payload))
        out += payload
    out += struct.pack("<B", 1) + b"#EndOfFile#\x00" + struct.pack("<I", 0)
    out += struct.pack("<f", resolution)
    return out


def make_uvset_tagg(faces, uv_id=0):
    buf = bytearray(struct.pack("<I", uv_id))
    for verts, _, _ in faces:
        for _, _, u, v in verts:
            buf += struct.pack("<ff", u, v)
    return ("#UVSet#", bytes(buf))


def make_property_tagg(key, val):
    k = key.encode("ascii")[:63].ljust(64, b"\x00")
    v = val.encode("ascii")[:63].ljust(64, b"\x00")
    return ("#Property#", k + v)


def make_convex_box(x0, y0, z0, x1, y1, z1):
    pts = [
        (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
        (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1),
    ]
    quads = [
        (0, 3, 2, 1),
        (4, 5, 6, 7),
        (0, 1, 5, 4),
        (3, 7, 6, 2),
        (0, 4, 7, 3),
        (1, 2, 6, 5),
    ]
    return pts, quads


def main():
    points, uv_faces, sv_ring = build_aeds_model()
    pts_arr = np.array(points)

    lod0_normals = []
    lod0_faces = []
    for idx_tup, uv_tup, tex, mat in uv_faces:
        i0, i1, i2 = idx_tup
        n = compute_face_normal(pts_arr[i0], pts_arr[i1], pts_arr[i2])
        ni = len(lod0_normals)
        lod0_normals.append((float(n[0]), float(n[1]), float(n[2])))
        verts = [
            (i0, ni, uv_tup[0][0], uv_tup[0][1]),
            (i1, ni, uv_tup[1][0], uv_tup[1][1]),
            (i2, ni, uv_tup[2][0], uv_tup[2][1]),
        ]
        lod0_faces.append((verts, tex, mat))

    lod0_taggs = [
        make_property_tagg("LODNoShadow", "1"),
        make_uvset_tagg(lod0_faces, 0),
    ]

    # ShadowVolume 0.000 (10000.0): fan-triangulated closed 36-gon hull
    sv_sub = sv_ring[::2]
    n_sv = len(sv_sub)
    sv_center_2d = np.mean(sv_sub, axis=0)
    sv_pts = [(float(p[0]), float(p[1]), -HALF_Z_BODY) for p in sv_sub] + \
             [(float(p[0]), float(p[1]), +HALF_Z_BODY) for p in sv_sub] + \
             [(float(sv_center_2d[0]), float(sv_center_2d[1]), -HALF_Z_BODY),
              (float(sv_center_2d[0]), float(sv_center_2d[1]), +HALF_Z_BODY)]
    sv_cf = 2 * n_sv
    sv_cb = 2 * n_sv + 1
    sv_arr = np.array(sv_pts)
    sv_faces = []
    sv_normals = []

    def add_sv_tri(a, b, c, desired_n):
        fn = np.cross(sv_arr[b] - sv_arr[a], sv_arr[c] - sv_arr[a])
        if np.dot(fn, desired_n) < 0:
            b, c = c, b
        n = compute_face_normal(sv_arr[a], sv_arr[b], sv_arr[c])
        ni = len(sv_normals)
        sv_normals.append((float(n[0]), float(n[1]), float(n[2])))
        sv_faces.append(([(a, ni, 0.0, 0.0), (b, ni, 0.0, 0.0), (c, ni, 0.0, 0.0)], "", ""))

    for i in range(n_sv):
        j = (i + 1) % n_sv
        add_sv_tri(sv_cf, i, j, np.array([0, 0, -1.0]))
        add_sv_tri(sv_cb, n_sv + i, n_sv + j, np.array([0, 0, 1.0]))
        mid = 0.5 * (sv_sub[i] + sv_sub[j]) - sv_center_2d
        sn = np.array([mid[0], mid[1], 0.0])
        add_sv_tri(i, j, n_sv + j, sn)
        add_sv_tri(i, n_sv + j, n_sv + i, sn)

    sharp_buf = bytearray()
    for verts, _, _ in sv_faces:
        for k in range(3):
            sharp_buf += struct.pack("<II", verts[k][0], verts[(k + 1) % 3][0])
    sv_taggs = [("#SharpEdges#", bytes(sharp_buf))]

    # Geometry LOD (1e13)
    b1_pts, b1_q = make_convex_box(-0.140, 0.0, -0.044, 0.140, 0.210, 0.044)
    b2_pts, b2_q = make_convex_box(-0.095, 0.210, -0.036, 0.095, 0.262, 0.036)
    geo_pts = b1_pts + b2_pts
    geo_arr = np.array(geo_pts)
    geo_faces = []
    geo_normals = []
    for q in b1_q:
        n = compute_face_normal(geo_arr[q[0]], geo_arr[q[1]], geo_arr[q[2]])
        ni = len(geo_normals); geo_normals.append((float(n[0]), float(n[1]), float(n[2])))
        geo_faces.append(([(idx, ni, 0.0, 0.0) for idx in q], "", ""))
    for q in b2_q:
        q2 = [idx + 8 for idx in q]
        n = compute_face_normal(geo_arr[q2[0]], geo_arr[q2[1]], geo_arr[q2[2]])
        ni = len(geo_normals); geo_normals.append((float(n[0]), float(n[1]), float(n[2])))
        geo_faces.append(([(idx, ni, 0.0, 0.0) for idx in q2], "", ""))

    geo_sharp = bytearray()
    for verts, _, _ in geo_faces:
        for k in range(4):
            geo_sharp += struct.pack("<II", verts[k][0], verts[(k + 1) % 4][0])
    comp1 = bytes([1]*8 + [0]*8 + [1]*6 + [0]*6)
    comp2 = bytes([0]*8 + [1]*8 + [0]*6 + [1]*6)
    mass_data = struct.pack("<16f", *([2.5 / 16.0] * 16))
    geo_taggs = [
        ("#SharpEdges#", bytes(geo_sharp)),
        ("Component01", comp1),
        ("Component02", comp2),
        ("#Mass#", mass_data),
        make_uvset_tagg(geo_faces, 0),
    ]

    mem_pts = [(0.0, 0.135, 0.0)]
    mem_taggs = [("interaction_point", b"\x01")]
    lc_pts = [(-0.095, 0.0, -0.036), (0.095, 0.0, -0.036), (0.095, 0.0, 0.036), (-0.095, 0.0, 0.036)]

    p3d = bytearray()
    p3d += b"MLOD"
    p3d += struct.pack("<II", 257, 5)
    p3d += pack_lod(points, lod0_normals, lod0_faces, lod0_taggs, 0.0)
    p3d += pack_lod(sv_pts, sv_normals, sv_faces, sv_taggs, 10000.0)
    p3d += pack_lod(geo_pts, geo_normals, geo_faces, geo_taggs, 1e13)
    p3d += pack_lod(mem_pts, [], [], mem_taggs, 1e15)
    p3d += pack_lod(lc_pts, [], [], [], 2e15)

    with open(OUT_P3D, "wb") as f:
        f.write(p3d)
    print(f"Written {OUT_P3D}: {len(p3d)} bytes, LOD0 pts={len(points)}, tris={len(lod0_faces)}")


if __name__ == "__main__":
    main()
