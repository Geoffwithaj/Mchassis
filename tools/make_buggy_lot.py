"""Writes the Buggy Lot into data/rally_tracks.json. Run from the repository root, then hangup_test, dirt_test,
gap_probe and make_race_lines."""
import json,math
def rnd(poly,r=0.5,hw=12,hd=9):
    out=[];n=len(poly)
    for i in range(n):
        a,b,c=poly[i-1],poly[i],poly[(i+1)%n]
        if abs(abs(b[0])-hw)<.01 or abs(abs(b[1])-hd)<.01: out.append(b);continue
        u=(a[0]-b[0],a[1]-b[1]);v=(c[0]-b[0],c[1]-b[1]);lu=math.hypot(*u);lv=math.hypot(*v)
        k=min(r,lu*0.48,lv*0.48)
        p=(b[0]+u[0]/lu*k,b[1]+u[1]/lu*k);q=(b[0]+v[0]/lv*k,b[1]+v[1]/lv*k)
        for j in range(5):
            t=j/4
            out.append(tuple((1-t)**2*p[m]+2*t*(1-t)*b[m]+t*t*q[m] for m in (0,1)))
    return [[round(x,3),round(y,3)] for x,y in out]
islands=[
 [(-8.8,-5.8),(9,-5.8),(9,-5.3),(-2.4,-5.3),(-2.4,-0.8),(-6.8,-0.8),(-6.8,4.4),(-8.8,4.4)],
 [(0.4,-2.3),(12,-2.3),(12,-0.8),(0.4,-0.8)],
 [(0.4,2.4),(9,2.4),(9,3.9),(0.4,3.9)],
 [(-4,2.4),(-2.4,2.4),(-2.4,7.1),(9,7.1),(9,9),(-4,9)]]
way=[(-7,-7.5),(-4,-7.45),(0,-7.4),(5,-7.4),(8.4,-7.4),(10.2,-6.8),(10.8,-5.4),(10.1,-4.1),(8.2,-3.8),(4,-3.8),(1.2,-3.8),(-0.4,-3.4),(-0.65,-2.2),(-0.62,0.8),(-0.65,3.4),(-0.6,4.8),(0.8,5.5),(3.5,5.5),(7,5.5),(9.6,5.4),(10.6,4.2),(10.4,2),(9,0.9),(6,0.8),(0,0.8),(-3.6,0.8),(-5,1.4),(-5.4,3),(-5.6,5.2),(-6.8,6.5),(-8.8,6.7),(-10.2,5.9),(-10.5,3.5),(-10.4,-1),(-10.4,-5.4),(-9.6,-7),(-8.4,-7.5)]
line=[]
n=len(way)
for i in range(n):
    p0,p1,p2,p3=(way[(i+k-1)%n] for k in range(4))
    steps=max(1,round(math.dist(p1,p2)/0.5))
    for s in range(steps):
        t=s/steps
        line.append([round(0.5*(2*p1[m]+(p2[m]-p0[m])*t+(2*p0[m]-5*p1[m]+4*p2[m]-p3[m])*t*t+(3*p1[m]-p0[m]-3*p2[m]+p3[m])*t**3),3) for m in (0,1)])
def along(x,z):
    L=0;best=None
    for i in range(len(line)):
        a,b=line[i],line[(i+1)%len(line)]
        d=math.dist((x,z),a)
        if best is None or d<best[0]: best=(d,L)
        L+=math.dist(a,b)
    return round(best[1],2),L
H,H2=0.28,0.12          # Gap jump: take-off and landing heights (m)
LIP,FAR=0.05,-1.35      # x of the take-off lip and of the landing's crest
BACKF,FRONTF=0.4,0.45   # Lengths of the faces that slope down into the lower lane
cross=[[LIP,1.5,H,0.0,BACKF],[FAR,FRONTF,H2,0.1,1.8]]
whoop=[[x,0.4,0.045,0.05,0.4] for x in (6.6,5.2,3.8)]
mounds=[{"jump":cross[0],"lane":[-0.8,2.4]},{"jump":cross[1],"lane":[-0.8,2.4]},
 {"jump":[-1.0,1.5,0.22,0.35,2.6],"lane":[-9.0,-5.8],"way":1},
 {"jump":[3.5,1.4,0.21,0.3,2.4],"lane":[3.9,7.1],"way":1}]+[{"jump":w,"lane":[-5.3,-2.3]} for w in whoop]
gates=[[[-5.5,-9],[-5.5,-5.8],[1,0]],[[6,-9],[6,-5.8],[1,0]],[[9,-5.55],[12,-5.55],[0,1]],[[1.8,-5.3],[1.8,-2.3],[-1,0]],[[-2.4,-1.6],[0.4,-1.6],[0,1]],[[2,3.9],[2,7.1],[1,0]],[[9,3],[12,3],[0,-1]],[[4,-0.8],[4,2.4],[-1,0]],[[-4.2,-0.8],[-4.2,2.4],[-1,0]],[[-6.8,3.2],[-4,3.2],[0,1]],[[-12,0],[-8.8,0],[0,-1]]]
arrows=[[[-3.8,-7.45],[1,0]],[[10.7,-5],[0,1]],[[8,-3.8],[-1,0]],[[-0.9,-3],[0,1]],[[-0.8,3.6],[0,1]],[[8,5.5],[1,0]],[[10.5,2.6],[0,-1]],[[4.5,0.8],[-1,0]],[[-5.3,2.6],[0,1]],[[-7.5,6.7],[-1,0]],[[-10.4,2],[0,-1]],[[-10.4,-4],[0,-1]]]
s,total=along(LIP,0.8)
d={"name":"Buggy Lot","notes":"Made up: a walled 24 x 18 m dirt square, about %d m round. Two table-top jumps, three whoops, and a gap jump over the lane that crosses under it. No walls in the flight path, so a car that falls short drives out along the lower lane."%round(total,-1),
 "surface":"loose_dirt","class":"rally","half_width":12.0,"half_depth":9.0,"corner_chamfer":0.9,"spawn":[-7.0,-7.5],"spawn_heading":[1,0],
 "islands":[rnd(p) for p in islands],"mounds":mounds,"crests":[[s]+cross[0][1:]],"arrows":arrows,"gates":gates,"line":line}
path='data/rally_tracks.json';t=open(path).read()
if '"buggy_lot"' in t: t=t[:t.index(',\n  "buggy_lot"')]+'\n}\n'
body=",\n".join('    %s: %s'%(json.dumps(k),json.dumps(v)) for k,v in d.items())
t=t.rstrip()[:-1].rstrip()+',\n  "buggy_lot": {\n'+body+'\n  }\n}\n'
json.loads(t);open(path,'w').write(t);print(total,s)
