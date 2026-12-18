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
        if key == 'Walnut' and -100 < z < 121:
            # Asymmetric inlet. The ledge on the right slopes away from the
            # metal seat. Keep a narrow rolled edge where it meets the side.
            q = np.clip(min((z+100)/31, (121-z)/45), 0, 1)
            weight = q*q*(3-2*q)
            ledge = np.array([(26, -10), (25.99, -7.6), (25.89, -6.3),
                              (25.73, -5.84), (25.44, -5.42), (23, -2.84),
                              (22.5, -2.39), (22.13, -2.13), (21.74, -2.08),
                              (21.28, -2.11), (21.1, -2.5), (19.4, -2.5), (0, -2.5)])
            ledge[0, 0] = width
            ledge[1:, 0] *= width/26
            ledge[:, 1] += top
            # A staggered ramp at either end rounds off the ends of the cut.
            end = np.clip(np.maximum((-z-43)/11, (z-20)/16), 0, 1)
            lift = end**2*(3-2*end)
            ledge[:, 1] += lift*np.array([0, .4, 1.9, 2.3, 2.6, 2.7, 2.7, 2.7, 2.7, 2.7, 2.6, 2.6, 2.6])
        xy = oval(width, .5*(top-base), 48, power_xy)
        ring = section((0, .5*(top+base), z), xy, 2)
        if key == 'Walnut' and -100 < z < 121:
            # Move the upper quadrant and blend the lower cheek into it.
            old_y = ring[0, 1]
            ring[:13, :2] += weight*(ledge-ring[:13, :2])
            ring[-11:, 1] += (ring[0, 1]-old_y)*np.linspace(0, 1, 12)[1:]**2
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
        (-56, 11.7, -39, 25.6, .54), (-53, 10.8, -39, 25.9, .54),
        (-51, 7.3, -39, 26, .54), (-48, 4.4, -39, 26, .54),
        (-44, 3, -39, 26, .54), (-40, 2.7, -39, 26, .54),
        (18, 2.7, -39, 26, .54), (24, 3.1, -39, 26, .54),
        (29, 4.6, -39, 26, .54), (33, 6.9, -39, 26, .54),
        (38, 7.3, -39, 26, .54), (47, 7, -39, 26, .53),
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


def receiver_window():
    # Clockwise outline in side view. The forward end rolls down to a
    # deeper sill while the rear end is close to square.
    outline = interpolate([
        (-50, 16), (-49.6, 19.8), (-48.2, 23), (-46.1, 25.3), (-43.2, 26.3),
        (-39, 26.5), (-26, 26.5), (-10, 26.5), (6, 26.5), (15.7, 26.5),
        (17.4, 26.1), (18.1, 25.2), (18.3, 23.5), (18.3, 11.4),
        (18.1, 10.3), (17.6, 9.95), (16.3, 9.9), (5.3, 9.9),
        (3.3, 9.7), (1.7, 8.9), (-1.4, 6.8), (-3.2, 6.2), (-5.6, 6.1),
        (-24, 6.1), (-40.4, 6.1), (-44, 6.4), (-46.8, 7.7),
        (-48.6, 9.8), (-49.7, 12.7), (-50, 16)], 3)[:-1]
    normal = np.roll(outline, -1, 0)-np.roll(outline, 1, 0)
    normal = normal[:, ::-1]*[-1, 1]
    normal /= np.linalg.norm(normal, axis=1)[:, None]
    # Map each quadrant to one side of the outer plate, preserving corners.
    outer = np.empty_like(outline)
    corners = [(-63, 29), (70, 29), (70, -8), (-63, -8), (-63, 29)]
    for i, (a, b) in enumerate([(3, 10), (10, 15), (15, 26), (26, 32)]):
        idx = np.arange(a*3, b*3) % len(outline)
        outer[idx] = np.linspace(corners[i], corners[i+1], len(idx), endpoint=False)
    def ring(x, zy):
        return section((x, 0, 0), zy[:, ::-1], 0)
    rim = outline+.47*normal
    skin('Receiver', [ring(21.2, outer*(1-f)+rim*f) for f in [0, .34, .70, .93, 1]]+
         [ring(x, outline+normal*w) for x, w in
          [(21.14, .28), (21.02, .12), (20.83, .03), (20.65, 0), (20.24, 0)]], False)
    skin('Blue', [ring(20.24, outline), ring(19.9, outline), ring(19.6, outline+.3*normal)], False)
    block('Dark', (11, 16, 4), (2, 32, 127), .5, 0)
    block('Dark', (14, 9.6, -16), (5, 1.6, 67), .32, 0)
    block('Blue', (14, 24.6, -12), (4, 2.4, 63), .45, 0)
    block('Steel', (13, 15, -48), (6, 21, 4.2), .7, 0)
    block('Blue', (14.5, 7.95, -15), (6.7, 1.2, 64), .38, 0)
    block('Nickel', (15.6, 8.37, -28), (1.8, .53, 20), .21, 0)
    block('Well', (12.1, 17.2, -17), (1, 11.8, 56), .36, 0)
    for z in (-42, -38, -34, -30, -26, -22, -18, -14, -10, -6):
        block('Steel', (13, 22, z), (1.25, 1.65, 3.4), .47, 0, 2)
    # The nearest surfaces just inside the window catch light as it opens.
    turned('Blue', (8, 16, 0), [(-49, 9), (-46, 9), (-45.3, 8.4),
                                (-45.25, 6.2), (-46, 5.8)], n=28, caps=False)


def receiver_hull():
    # The crown flows into the sloped heel. Omit the right face over the
    # port and share the border with the window panel instead.
    knots = [(-66, 31, 19.5), (-65, 32.8, 20.8), (-63, 33.5, 21.2),
             (70, 33.5, 21.2), (70.3, 33.5, 21.2), (85, 32.6, 21), (97, 30.5, 20.7),
             (109, 26.8, 19.8), (118, 22.6, 18.2), (125, 17, 15)]
    rings = []
    for z, top, width in interpolate(knots, 5):
        shoulder = np.array([[1., 0], [.997, .075], [.983, .16], [.952, .24],
                             [.86, .397], [.68, .64], [.46, .829], [.22, .962], [0, 1]])
        crown = np.vstack((shoulder, shoulder[-2::-1]*[-1, 1]))
        xy = np.vstack((crown*[width, 4.5]+[0, top-4.5], [-width, -8], [width, -8], [width, -7.8], [width, top-4.7]))
        rings.append(section((0, 0, z), xy, 2))
    skin('Receiver', rings[:11])
    skin('Receiver', rings[15:])
    # The central shell is open on the right, including its two end faces.
    center = np.asarray(rings[10:16])
    # The sill and top edge meet the flat window panel here.
    center = center[:, :-2]
    count = center.shape[1]
    i = (np.arange(5)[:, None]*count+np.arange(count-1)).ravel()
    faces = np.vstack(([i, i+1, i+1+count], [i, i+1+count, i+count])).reshape(2, 3, -1)
    groups['Receiver'].append((center.reshape(-1, 3), faces.transpose(0, 2, 1).reshape(-1, 3)))


def bolt():
    # The brushed face rides behind the rim. The stepped front remains
    # visible in the dark recess while the handle is drawn back.
    block('Bolt:Plate', (17.1, 16.15, -12.1), (4.3, 22, 74.5), 1.3, 0)
    block('Bolt:Blue', (19.1, 25.8, -12), (1., 3.7, 75), .34, 0)
    block('Bolt:Dark', (19.25, 10.2, -37), (.45, 2.65, 22), .17, 0)
    block('Bolt:Nickel', (19.46, 10.3, -37.7), (.47, 1.47, 19), .19, 0)
    block('Bolt:Steel', (18.65, 18.8, -45.85), (1.83, 14.5, 7.3), .56, 0)
    block('Bolt:Well', (19.3, 19, -36.6), (1.1, 15.5, 15), .44, 0)
    # Swept paddle. Each cross section controls both the camber of the
    # two broad faces and the changing thickness at the lip.
    profiles = [
        (18, 17.8, -36.5, 6.95, 6.8, .29), (21.6, 17.8, -36.5, 6.95, 6.8, .27),
        (23, 17.7, -36.6, 6.8, 6.55, .29), (24.3, 17.3, -36.5, 6.65, 6.1, .32),
        (26, 16.85, -35.85, 6.48, 5.18, .34), (28, 16.65, -35.2, 6.45, 4.16, .37),
        (30.8, 16.42, -35.1, 6.52, 3.1, .39), (33.8, 16.24, -35.65, 6.61, 2.53, .4),
        (37, 16.07, -37.12, 6.65, 2.2, .4), (40, 16., -38.48, 6.64, 2.17, .43),
        (42.6, 16., -39.06, 6.45, 2.38, .45), (43.7, 16., -39.07, 6.16, 2.51, .53),
        (44.3, 16., -39.05, 5.76, 2.31, .55), (44.72, 16., -39., 5.12, 1.94, .61),
        (45., 16., -38.96, 4.28, 1.55, .69), (45.14, 16., -38.96, 3.42, 1.24, .73)]
    rings = []
    for x, y, z, h, w, p in interpolate(profiles, 3):
        yz = oval(h, w, 36, p)
        yz[:, 1] += .58*(yz[:, 0]/h)**2
        rings.append(section((x, y, z), yz, 0))
    skin('Bolt:Paddle', rings)


def receiver():
    receiver_hull()
    receiver_window()
    bolt()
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
