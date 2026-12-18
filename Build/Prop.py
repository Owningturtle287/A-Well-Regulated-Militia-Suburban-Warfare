"""Game-space exterior mesh for the shared 10/22 rig.

Run from the project root with numpy, scipy and embreex. Coordinates are
illustration units in the existing hand rig. Surfaces overlap deliberately.
Static pieces batch by finish and moving pieces batch by animation pivot.
"""
from collections import defaultdict
from math import pi
from pathlib import Path
import json
import struct
import zlib

import numpy as np
from embreex import rtcore_scene
from embreex.mesh_construction import TriangleMesh
from scipy.interpolate import PchipInterpolator

groups = defaultdict(list)


def power(a, p):
    return np.sign(a) * abs(a)**p


def interpolate(knots, steps):
    k = np.arange(len(knots))
    return PchipInterpolator(k, knots)(np.linspace(0, k[-1], steps*k[-1]+1))


def skin(material, rings, caps=True, reverse=False):
    """Stitch cross sections, splitting end normals at the edge."""
    a = np.array(rings, dtype=float)
    rows, cols, _ = a.shape
    ids = np.arange(rows*cols).reshape(rows, cols)
    i = ids[:-1].ravel()
    j = np.roll(ids[:-1], -1, axis=1).ravel()
    tris = [np.array([i, j, j+cols]).T, np.array([i, j+cols, i+cols]).T]
    pts = [a.reshape(-1, 3)]
    if caps:
        for end in (0, -1):
            start = sum(map(len, pts))
            cap = a[end, ::-1] if end == 0 else a[end]
            pts.extend([cap, cap.mean(axis=0, keepdims=True)])
            rim = start + np.arange(cols)
            tris.append(np.array([rim, np.roll(rim, -1), rim*0+start+cols]).T)
    f = np.vstack(tris)
    groups[material].append((np.vstack(pts), f[:, ::-1] if reverse else f))


def oval(w, h, n, p=1):
    a = np.arange(n)*2*pi/n
    return np.column_stack((w*power(np.cos(a), p), h*power(np.sin(a), p)))


def section(center, xy, axis):
    n = len(xy)
    return np.roll(np.column_stack((xy, np.zeros(n))), axis+1, axis=1)+center


def turned(key, center, profile, axis=2, n=32, caps=True):
    skin(key, [section(np.array(center)+np.eye(3)[axis]*d, oval(r, r, n), axis)
               for d, r in profile], caps)


def block(key, center, size, bevel=.6, axis=2, steps=4):
    """Rounded rectangle with small edge rolls, with depth along axis."""
    u, v, depth = np.roll(np.asarray(size)*.5, -axis-1)
    bevel = min(bevel, .89*min(u, v, depth))
    rings = []
    for side in (-1, 1):
        for angle in ([0, pi/4, pi/2] if side < 0 else [pi/2, pi/4, 0]):
            radius = bevel*(.04+.96*np.sin(angle))
            corners = []
            for k, (sx, sy) in enumerate([(1, 1), (-1, 1), (-1, -1), (1, -1)]):
                a = np.linspace(k, k+1, steps)*pi/2
                corners.extend(zip(sx*(u-bevel)+radius*np.cos(a), sy*(v-bevel)+radius*np.sin(a)))
            d = side*(depth-bevel+.99*bevel*np.cos(angle))
            rings.append(section(np.asarray(center)+np.eye(3)[axis]*d, corners, axis))
    skin(key, rings)


def stock_shell(key, knots, steps=3, butt=False):
    rings = []
    for z, top, base, width, power_xy in interpolate(knots, steps):
        xy = oval(width, .5*(top-base), 48, power_xy)
        ring = section((0, .5*(top+base), z), xy, 2)
        if butt:
            h = np.clip((ring[:, 1]-base)/(top-base), 0, 1)
            ring[:, 2] -= 14*np.sin(pi*h)*np.clip((z-385)/76, 0, 1)
            ring[:, 2] -= 10*(1-h)
        rings.append(ring)
    skin(key, rings)


def strap(key, path, width, radius, offset=0, n=16):
    points = interpolate(path, 4)
    tangent = np.gradient(points, axis=0)
    tangent /= np.linalg.norm(tangent, axis=1)[:, None]
    x, r = oval(width, radius, n, .42).T
    skin(key, [np.column_stack((x+offset, y+r*dz, z-r*dy))
               for (y, z), (dy, dz) in zip(points, tangent)])


def fastener(center, axis, r, side=1, slot=True, key='Nickel', shade='Dark'):
    normal = np.eye(3)[axis]*side
    center = np.array(center)
    turned(shade, center, [(-.45, r*1.17), (.45, r*1.17)], axis, 24)
    turned(key, center+normal*.52, [(-.30, .88*r), (0, r), (.29, .88*r)], axis, 24)
    if slot:
        block(shade, center+normal*.84, np.roll([r*1.55, .33*r, .16], axis+1), .07, axis, 2)
    else:
        turned(shade, center+normal*.85, [(-.09, r*.49), (.09, r*.49)], axis, 6)


def furniture():
    # Front tip, shallow forearm, inletting line, wrist and raised comb.
    stock_shell('Walnut', [
        (-381, 7, -17, 11, .59), (-378, 12, -21, 16, .61),
        (-372, 13, -22, 19, .60), (-346, 13, -23, 20, .60),
        (-254, 13, -28, 21, .60), (-152, 13, -35, 23, .58),
        (-72, 13, -38, 25, .54), (-65, 12, -38.5, 25, .52),
        (-58, 6, -39, 25.5, .54), (-49, 3, -39, 26, .54),
        (34, 3, -39, 26, .54), (47, 6, -39, 26, .53),
        (72, 7, -39, 25, .56), (91, 10, -39, 24.5, .60),
        (109, 16, -39, 24.5, .65), (119, 19, -39.5, 24, .71),
        (129, 17, -41, 23.5, .79), (149, 5, -49, 22.5, .84),
        (162, -3, -63, 21, .86), (174, -10, -85, 21.5, .88),
        (180, -11, -97, 22, .86), (187, -12, -99, 23, .84),
        (201, -11, -98, 23, .84), (220, -8, -93, 24, .88),
        (236, -8, -90, 24.5, .9), (260, -10, -96, 25, .9),
        (337, -18, -123, 26.5, .86), (406, -25, -149, 27.5, .82),
        (459, -31, -158, 28, .81), (470, -33, -158, 27, .81)], butt=True)
    stock_shell('Rubber', [(465, -31, -158, 28, .8), (471, -31, -159, 28.5, .8),
                           (479, -32, -158, 28, .82), (483, -36, -155, 26, .84)], butt=True)
    stock_shell('Dark', [(468, -30.7, -158.6, 28.6, .8), (470, -30.8, -159, 28.7, .8)], butt=True)
    for y in [-56, -132]:
        z = 483-14*np.sin(pi*(y+155)/119)-10*(1-(y+155)/119)
        fastener([0, y, z], 2, 4, key='Blue')
    # The band wraps the exposed barrel as well as the forearm.
    yx = [(0, 32), (-8, 30.4), (-13.4, 25.6), (-16, 18), (-19.5, 15.2),
          (-21.6, 11.5), (-23.2, 1), (-22, -12), (-18, -21), (-9, -26),
          (-6.4, -28), (-5, -36), (0, -38)]
    half = interpolate(yx, 3)
    cross = np.vstack((half, half[-2:0:-1]*[-1, 1]))
    skin('Blue', [section((0, 0, z), cross*k, 2) for z, k in
                  [(-344, .953), (-343.5, .989), (-342, 1), (-331, 1), (-330, .98), (-329.8, .95)]])
    for s in [-1, 1]:
        fastener((s*5.2, -31, -336.7), 0, 4.1, s)
    fastener((0, -38, -91), 1, 5.2, -1, False, 'Blue')
    block('Dark', (0, -39, -5), (40, 2.5, 58), 1.1, 1)


def barrel():
    shaft = (0, 18, 0)
    turned('Steel', shaft, [(-608, 9), (-591, 9.3), (-585, 9.1), (-379, 10.1),
                             (-245, 10.7), (-102, 12.6), (-68, 13.5), (-61, 13.5)], n=56)
    turned('Blue', shaft, [(-612, 10.3), (-611.7, 11.4), (-610.6, 12.2), (-591, 12.2),
                           (-589.6, 11.9), (-588, 10), (-587, 9.6)], n=56)
    turned('Nickel', shaft, [(-612.3, 7.4), (-612, 8.8)], n=48)
    turned('Dark', shaft, [(-612.6, 5.6), (-612.2, 7.6)], n=48)
    turned('Well', shaft, [(-612.7, 5.35), (-612.5, 5.8)], n=48)
    # Front ramp and bead. Rear leaf, hinge, notch and white sight line.
    block('Blue', (0, 30.2, -600), (12, 5.8, 22), 1.3)
    block('Steel', (0, 33.4, -599), (13, 2.2, 14), .7)
    stock_shell('Blue', [(-608, 36, 33, 3.6, .36), (-605, 45, 33, 3.4, .4),
                         (-601, 48.5, 33, 2.3, .4), (-594, 48.5, 33, 2.3, .43),
                         (-593, 46, 33, 2.6, .41), (-591, 34, 33, 3, .4)])
    turned('Gold', (0, 47.7, 0), [(-601, 1.25), (-594, 1.95), (-592.3, 1.9), (-591.6, 1.35)])
    block('Blue', (0, 30, -121), (22, 5, 32), 1.3)
    block('Dark', (0, 33, -119), (20, 2.3, 29), .6)
    turned('Steel', (0, 35, -114), [(-13, 3.7), (-12, 4.3), (12, 4.3), (13, 3.7)], 0, 24)
    block('Blue', (0, 39, -115), (24, 9.2, 5), 1.6, 0)
    for s in [-1, 1]:
        fastener((s*13, 35, -114), 0, 2.4, s, False)
        stock_shell('Blue', [(-119, 44, 39, 5.4, .44), (-118, 49, 39, 5.5, .36),
                             (-115, 50, 38, 5.4, .34), (-113, 49, 38, 5.4, .34)],
                    steps=2)
        pts, _ = groups['Blue'][-1]
        pts[:, 0] += s*9.3
        block('Ivory', (s*6.3, 47.6, -112.9), (4.1, 1.4, .42), .2)
        for h in (40, 42, 44):
            block('Nickel', (s*11, h, -112.45), (3.5, .42, .32), .11, steps=2)
    block('Ivory', (0, 41.3, -112.25), (1.45, 4, .4), .19)
    fastener((0, 34, -129), 1, 2.4)


def receiver():
    # Recessed right wall with a dark reveal. Its outer lip masks the moving plate.
    stock_shell('Steel', [(-67, 29, 1, 17, .3), (-65, 32, 0, 19, .27),
                         (-62, 33.5, 0, 19, .28), (69, 33.5, 0, 19, .28),
                         (91, 31.6, 1, 18, .35), (108, 27.7, 5, 16, .53),
                         (122, 20, 9, 11, .65), (126, 16, 12, 7, .8)])
    block('Receiver', (-19, 16, 11), (6, 28, 153), 2.5, 0)
    block('Well', (19.3, 16, 14), (1, 22, 137), .4, 0)
    # Soft reveal behind the bolt as it runs past the recessed window.
    block('Dark', (19.92, 10, -13), (.36, 3.8, 65), .14, 0)
    block('Blue', (19.92, 23.6, -11), (.36, 1.8, 68), .14, 0)
    block('Dark', (19.92, 15.2, 49), (.36, 4, 63), .14, 0)
    # Top and bottom rails and the stepped rear of the ejection window.
    for y, h, z, length in [(28.1, 7.8, 11, 152), (4, 7, 11, 152),
                            (16, 20, -55, 20), (21.2, 7, 52, 68),
                            (9, 4.6, 52, 68), (15, 18, 83, 8)]:
        block('Receiver', (20.2, y, z), (4.5, h, length), 1.0, 0)
    # Silhouette is maintained on the tapered tail by the underlying crown.
    block('Bolt:Plate', (20.3, 15.7, -16), (2.9, 18.8, 63), .94, 0)
    block('Bolt:Dark', (21.85, 10.5, -35), (.35, 2.2, 18), .16, 0)
    block('Bolt:Nickel', (22, 10.7, -35.8), (.45, 1.6, 14), .19, 0)
    turned('Bolt:Blue', (0, 14.5, 9), [(20, 3.3), (24, 3.4), (26, 3), (36, 3.5)], 0)
    turned('Bolt:Steel', (0, 14.5, 9), [(30.5, 4), (32.5, 6.3), (37, 5.8),
                                         (39, 6.7), (42.4, 7.2), (43.6, 6.4)], 0)
    for x in (39.5, 40.7, 41.9):
        turned('Bolt:Dark', (0, 14.5, 9), [(x, 6.96), (x+.48, 7.16)], 0, 20)
    fastener((43.6, 14.5, 9), 0, 4.1, 1, False, 'Bolt:Blue', 'Bolt:Dark')
    # Split top adapter with transverse reliefs and four countersunk heads.
    block('Blue', (0, 34, 9), (25, 3.2, 141), 1.3)
    for side in (-1, 1):
        block('Dark', (side*10, 36.1, 9), (6.3, 3, 140), .6)
        for z, length in [(-52, 17), (-29, 20), (0, 29), (29, 20), (61, 35)]:
            block('Blue', (side*10.4, 39.2, z), (8.2, 4.6, length), .87)
    for z in (-51, -29, 25, 60):
        fastener((0, 35.55, z), 1, 3.6, slot=False, key='Steel')


def controls():
    block('Housing', (0, -39, 72), (30, 7, 96), 3)
    stock_shell('Housing', [(18, -37, -42, 10, .43), (28, -37, -48, 15, .4),
                            (37, -36, -54, 15.5, .36), (48, -36, -54, 15, .43),
                            (58, -37, -45, 14, .41), (73, -37, -41, 11, .44)])
    strap('Housing', [(-42, 43), (-50, 53), (-65, 57), (-73, 65), (-75, 78),
                      (-75, 91), (-71, 103), (-64, 109), (-53, 110), (-40, 111)], 10.5, 2.9)
    path = [(-40, 81), (-46, 87), (-54, 92), (-59, 92), (-64, 89), (-67, 85)]
    strap('Trigger:Blue', path, 5.1, 3.4)
    for x in (-3, 0, 3):
        strap('Trigger:Dark', [(y, z-3.2) for y, z in path[1:-1]], .34, .35, x, 8)
    strap('Release:Housing', [(-39, 22), (-47, 20), (-55, 16), (-62, 14)], 8.7, 2.7)
    for y in (-56, -58.5, -61):
        block('Release:Dark', (0, y, 11.7+(y+61)*.27), (15, 1, 1.1), .43, 0, 2)
    strap('Blue', [(-40, 30), (-49, 27), (-53, 25)], 4.3, 1.9, -9)
    for s in [-1, 1]:
        fastener((s*15.2, -43.2, 31), 0, 2.4, s, False, 'Blue')
        turned('Dark', (0, -46, 44), sorted([(s*15, 7.1), (s*16, 7.4)]), 0)
        profile = [(10, 5.6), (18, 5.9), (19.1, 5.6), (19.6, 4.9)]
        turned('Selector:Blue', (0, -46, 44), sorted((s*x, r) for x, r in profile), 0)
        for r in (2.8, 4.5):
            turned('Selector:Dark', (0, -46, 44), [(s*19.8, r), (s*19.9, r-.57)], 0, 32, False)
    for s in (-1, 1):
        for r in (2.9, 4.6):
            turned('Selector:Nickel', (s*19.74, -46, 44), [(-.14, r), (.14, r)], 0, 32, False)
    turned('Selector:Signal', (0, -46, 44), [(-18, 5.98), (-15.1, 5.98)], 0)


def magazine():
    # In the reference view the exposed drop is about 5/37 of the rifle
    # silhouette. Stretch along the curve, not the vertical bounding box.
    def arc(cross, angles):
        x, radius = np.asarray(cross).T
        r = 174+radius
        return [np.column_stack((x, -39-r*np.sin(a), -183+r*np.cos(a))) for a in angles]

    # Moulded shoulders, centre seam, relieved side faces, rolled base.
    rim = [(0, -23.8), (1, -24.15), (8.9, -24.1), (10.3, -23.6),
           (12.8, -21), (13.2, -20.3), (13.2, -19.1), (14.2, -18.8),
           (16.2, -16.4), (16.4, -15.6), (16.4, -10), (16.4, 0),
           (16.4, 10), (16.4, 15.6), (16.2, 16.4), (14.2, 18.8),
           (13.2, 19.1), (13.2, 20.3), (12.8, 21), (10.3, 23.6),
           (8.9, 24.1), (1, 24.15), (0, 23.8)]
    body = np.array(rim+[(-x, y) for x, y in rim[-2:0:-1]])
    # X cross radius follows the downward tangent.
    shell = arc(body, np.linspace(-.03, .823, 36))
    for k, angle in [(.996, .838), (.97, .848), (.908, .857), (.83, .86)]:
        shell.extend(arc(body*k, [angle]))
    skin('BX25:Polymer', shell)
    for s in (-1, 1):
        # Inset plate outline and satin recessed lettering field.
        for key, w, d, t in [('Dark', 9.7, 16.5, 0), ('Badge', 9.05, 16.74, .004)]:
            panel = [(s*16.1, -w), (s*d, -w), (s*d, w), (s*16.1, w)]
            skin('BX25:'+key, arc(panel, np.linspace(.077+t, .739-t, 34)), reverse=s<0)
        y = -39-174*np.sin(.802)
        z = -183+174*np.cos(.802)
        fastener((s*16.55, y, z), 0, 3.22, s, False, 'BX25:Nickel', 'BX25:Dark')
        for r in (19.2, -19.2):
            bead = oval(.56, .56, 8)+[s*13.47, r]
            skin('BX25:Dark', arc(bead, np.linspace(.015, .817, 28)))
    block('BX25:Polymer', (0, -27, -9), (33.4, 27, 47), 3.1, 1)
    block('BX25:Dark', (0, -15, -9), (33, 3.2, 46), 1.3, 1)
    block('BX25:Nickel', (0, -12, -9), (25, 4.6, 41), 2.1, 1)
    block('BX25:Dark', (0, -9.6, -9), (14, 1, 34), .4)
    for s in (-1, 1):
        block('BX25:Nickel', (s*9, -9.1, -9), (3.6, 4.2, 35), 1.4)
    for z in (-32, 14):
        turned('BX25:Nickel', (0, -22, z), [(-1.6, 3.6), (1.6, 3.6)], n=20)


def combine(chunks):
    points, triangles = [], []
    start = 0
    for v, t in chunks:
        points.append(v)
        triangles.append(t+start)
        start += len(v)
    v, t = np.vstack(points), np.vstack(triangles)
    normals = np.zeros_like(v)
    a, b, c = v[t].transpose((1, 0, 2))
    face = np.cross(b-a, c-a)
    lengths = np.linalg.norm(face, axis=1)
    assert np.all(lengths > 1e-10), "zero-area face"
    face /= lengths[:, None]
    for j in range(3):
        np.add.at(normals, t[:, j], face)
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    assert np.isfinite(normals).all()
    return v, normals, t


def bake(parts):
    # Short-range ambient occlusion. A separate scene for each moving assembly
    # prevents shadows from the stock travelling with a detached magazine.
    scenes = {}
    meshes = []
    for (joint, _), (v, _, t) in parts.items():
        if joint not in scenes:
            scenes[joint] = rtcore_scene.EmbreeScene()
        meshes.append(TriangleMesh(scenes[joint], v[t].astype('f')))
    for (joint, _), (v, normal, t) in parts.items():
        origin = (v+.15*normal).astype('f')
        dark = np.zeros(len(v))
        samples = 80
        for i in range(samples):
            # Cosine-weighted hemisphere from a Fibonacci sphere.
            z = 1-2*(i+.5)/samples
            a = i*2.39996323
            d = np.array([np.cos(a)*np.sqrt(1-z*z), np.sin(a)*np.sqrt(1-z*z), z])
            direction = normal+d
            direction /= np.maximum(np.linalg.norm(direction, axis=1)[:, None], 1.e-9)
            distance = scenes[joint].run(origin, direction.astype('f'), query='DISTANCE')
            dark += np.maximum(0, 1-distance/19)**2
        yield np.clip(1-.85*dark/samples, .24, 1)


def write():
    parts = {}
    for name, chunks in groups.items():
        joint, _, finish = name.rpartition(':')
        parts[(joint or 'Body', finish)] = combine(chunks)
    header = []
    raw = bytearray()
    for ((joint, finish), (v, n, t)), ao in zip(parts.items(), bake(parts)):
        header.append([joint, finish, len(v), t.size])
        for array, dtype in [(v*.001, '<f4'), (n, '<f4'), (np.rint(255*ao), 'u1'), (t[:, ::-1], '<i4')]:
            raw.extend(array.astype(dtype).tobytes())
    meta = json.dumps(header).encode()
    blob = struct.pack('<I', len(meta))+meta+raw
    Path('Art/Classic.bin').write_bytes(struct.pack('<I', len(blob))+zlib.compress(blob, 9))
    print(sum(x[3]//3 for x in header), 'triangles in', len(header), 'surfaces')


if __name__ == '__main__':
    furniture()
    barrel()
    receiver()
    controls()
    magazine()
    write()
