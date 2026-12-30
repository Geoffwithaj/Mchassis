"""Independent check of the sim: a separate double-track car model solved by SciPy, sharing no code with src/physics.

    godot --headless --path . -s tools/export_check.gd | grep "^{" > /tmp/check.json
    python3 tools/check_model.py /tmp/check.json          (needs numpy and scipy)

Flat carpet, throttle and steering fixed. The body is planar with instant weight transfer, so expect a few percent of
difference, not a match to the last digit. See docs/physics-check.md.
"""
import json,sys,numpy as np
from math import *
from scipy.integrate import solve_ivp
SIM = json.load(open(sys.argv[1]))
G = 9.81
IW = 1.8e-5  # One wheel's inertia (kg m2)
def tyre(t,surf,front,glue,sauce,fz,kappa,vlat,den,cam):
    mu=surf['mu_base']*t.get('grip_multiplier',1)*sauce*min(max(fz/3.2,.25),3)**(-t.get('load_sensitivity',.1))
    B=t.get('pacejka_b',1.35)*surf.get('cornering_stiffness_scale',1); lat=1.
    if front and glue: B*=.88; lat=.94
    C=t.get('pacejka_c',1.48);E=t.get('pacejka_e',-.25)
    x=kappa/max(t.get('peak_slip_ratio',.14),.04); y=-vlat/den/max(tan(radians(t.get('peak_slip_angle_deg',9.5))),.05)
    s=hypot(x,y)+1e-9; b=B*s; f=mu*fz*sin(C*atan(b-E*(b-atan(b))))/s
    return f*x, f*y*lat*min(max(1-.018*abs(cam+1.5),.8),1.03)
def run(p,steer,thr,v0,hold=False,T=3.):
    m,a,b,h,L=p['m'],p['a'],p['b'],p['h'],p['a']+p['b']; tr=[p['tf'],p['tr']]; R=[p['Rf'],p['Rf'],p['Rr'],p['Rr']]
    X=[a,a,-b,-b]; Y=[-tr[0]/2,tr[0]/2,-tr[1]/2,tr[1]/2]
    d=steer*radians(p['lock']); st=[d*(1-p['ack']*.14*steer)+radians(p['toef']), d*(1+p['ack']*.28*steer)-radians(p['toef']), radians(p['toer']),-radians(p['toer'])]
    Kf=(p['kf']/2+p['arbf'])*tr[0]**2; Kr=(p['kr']/2+p['arbr'])*tr[1]**2; sf=Kf/(Kf+Kr)
    M=p['motor']; w0=M['no_load_rpm']*2*pi/60; dr=[0,1] if p['dt']=='FWD' else [0,1,2,3]; Im=M['rotor_inertia']*p['fdr']**2; rr=p['surf']['rolling_resistance']
    oil=lambda c:.00012*(max(c,500)/1000)**.765
    cf=oil(p['oil']) if p['dt']=='FWD' else (1. if p['spoolf'] else oil(p['oilf'])); cr=0. if p['dt']=='FWD' else oil(p['oil'])
    Mi=np.eye(4)*IW
    for i in dr:
        for j in dr: Mi[i,j]+=Im/len(dr)**2
    Mi=np.linalg.inv(Mi)
    def f(t,z):
        vx,vy,r=z[:3]; w=z[3:7]; ax,ay=z[7],z[8]; u=hypot(vx,vy); th=thr
        if hold: th=min(max((v0-u)*3+z[9],0),1)
        fx=fy=mz=0.; tq=np.zeros(4)
        dn=.5*1.225*p['down']*u*u
        for i in range(4):
            front=i<2; side=1 if i%2 else -1
            fz=.5*(m*G+dn)*((b if front else a)/L)+(-1 if front else 1)*m*ax*h/L/2 - side*m*ay*h/tr[0 if front else 1]*(sf if front else 1-sf)
            fz=max(fz,0.); cx=vx-r*Y[i]; cy=vy+r*X[i]; c,s=cos(st[i]),sin(st[i])
            vl=cx*c+cy*s; vt=-cx*s+cy*c; den=max(abs(vl),.55); q=0,0
            if fz>0: q=tyre(p['tyf'] if front else p['tyr'],p['surf'],front,p['glue'],p['sauce'],fz,(w[i]*R[i]-vl)/den,vt,den,p['camf'] if front else p['camr'])
            gx=q[0]*c-q[1]*s; gy=q[0]*s+q[1]*c; fx+=gx; fy+=gy; mz+=X[i]*gy-Y[i]*gx
            tq[i]-=q[0]*R[i]+(.0006+fz*rr*R[i])*tanh(w[i]/.2)
        av=sum(w[i] for i in dr)/len(dr)
        if th>.01:
            e=min(th,1)*M['stall_torque_nm']*(1-min(max(av*p['fdr']/w0,-.5),1.2)); e=max(min(e,M['max_torque_nm']*p['punch']),-M['brake_torque_nm'])
            for i in dr: tq[i]+=e*p['fdr']*.9/len(dr)
        for l,cc in((0,cf),(2,cr)):
            if l==2 and p['dt']=='FWD': continue
            k=cc*(w[l]-w[l+1])+p['pre']*tanh((w[l]-w[l+1])/.2); tq[l]-=k; tq[l+1]+=k
        if p['dt']!='FWD':
            k=.5*(w[0]+w[1]-w[2]-w[3])*.5; tq[:2]-=k; tq[2:]+=k
        D=.5*1.225*p['drag']*u; Ax=(fx-D*vx)/m; Ay=(fy-D*vy)/m
        return np.r_[Ax+vy*r,Ay-vx*r,mz/p['Iz'],Mi@tq,(Ax-ax)/.02,(Ay-ay)/.02,(v0-u) if hold and abs(z[9]+(v0-u))<9 else 0]
    z0=np.r_[v0,0,0,[v0/R[i] for i in range(4)],0,0,.1]
    o=solve_ivp(f,(0,T),z0,method='BDF',rtol=1e-6,atol=1e-8,t_eval=np.arange(.5,T+.01,.5))
    return [(hypot(y[0],y[1]),abs(y[2]),abs(y[2])*hypot(y[0],y[1])/G) for y in o.y.T]
fm=lambda l,k:' '.join('%.2f'%q[k] for q in l)
for car, p in SIM.items():
    for sc, a in dict(quarter=(.5, .25, 5.), shut=(.5, 0., 5.), launch=(0., 1., 0.), corner=(1., 0., 4., True)).items():
        r = run(p, *a)
        k = 2 if sc == 'corner' else 0
        print('%-4s %-8s %-5s check %s   sim %s' % (car, sc, 'g' if k else 'm/s', fm(r, k), fm(p[sc], k)))
