"""Layered sword and bell one-shots. Run from the project root."""
import wave, math, random, struct
from math import exp, sin, tau, tanh
random.seed(21)
R=44100
def tone(f,t):return sin(tau*f*t)
def render(name,duration,metal):
 out=[]
 air=low=0
 for i in range(int(R*duration)):
  t=i/R
  noise=random.uniform(-1,1)
  air+=.29*(noise-air)
  low+=.037*(air-low)
  if metal:
   # Short, sharp contact followed by bronze partials and a low body.
   y=(noise-air)*exp(-47*t)*1.2
   for f,g,decay in [(184,.28,4),(368,.34,3),(749,.27,3.7),(1072,.14,5),(1510,.21,6),(2097,.15,5),(2983,.12,10),(4025,.10,7)]:
    y+=g*exp(-t*decay)*tone(f,t)
   y+=.85*exp(-13*t)*sin(tau*(78*t+3*(1-exp(-47*t))))
   if t>.082:y+=.32*exp(-10*(t-.082))*(tone(1105,t)+tone(1655,t))
  else:
   # Unsheathing scrape, wind edge, then a descending pressure wave.
   y=.34*exp(-17*t)*(tone(2600-3400*t,t)+air)
   y+=exp(-6*t)*(1.6*air+low*4+tone(430-310*t,t)*.22)
   u=max(0,t-.04)
   y+=min(1,u*210)*exp(-7*u)*(.86*sin(tau*(61*u+6*(1-exp(-27*u))))+.43*tone(170-85*u,u)+1.15*low)
  out.append(tanh(y*1.35)*min(1,t*1200,(duration-t)*18))
 with wave.open('assets/'+name+'.wav','wb') as w:
  w.setparams((1,2,R,0,'NONE',''))
  w.writeframes(b''.join(struct.pack('<h',int(a*26900)) for a in out))
 print(name,len(out)/R,max(map(abs,out)))
render("rift",.71,False)
render("resonance",1.13,True)
