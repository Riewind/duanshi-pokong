import wave,math,random,struct
from math import sin,exp,tau,tanh
random.seed(121)
for gold in (True,False):
 samples=[]
 rumble=0
 for i in range(44100*3//5):
  t=i/44100
  z=random.uniform(-1,1)
  rumble+=.09*(z-rumble)
  if gold:
   a=sum(amp*exp(-dec*t)*sin(tau*f*t) for amp,dec,f in [(1,6,986),(.58,8,1490),(.29,11,2657),(.24,5,990),(.4,7,493),(.18,17,3771)])+.38*z*exp(-85*t)
  else:
   a=0
   for offset,f in [(0,119),(.177,89)]:
    u=t-offset
    if u<0:continue
    w=tau*(u*f+7.2*(1-exp(-28*u)))
    a+=min(u*800,1)*exp(-14*u)*(sin(w)+.63*sin(2*w)+.39*sin(3*w)+rumble*2.5+.23*z*exp(-65*u))
   a=tanh(a*1.6)
  samples.append(a*min(1,t*900,(.6-t)*33))
 with wave.open('assets/'+('bell' if gold else 'drums')+'.wav','wb') as w:
  w.setparams((1,2,44100,0,'NONE',''))
  scale=(27700 if gold else 22500)/max(map(abs,samples))
  w.writeframes(b''.join(struct.pack('<h',int(a*scale)) for a in samples))
