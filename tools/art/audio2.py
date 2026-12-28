src=open(__import__('os').path.expanduser('~/work/audio.py')).read()
head=src[:src.index('# ---- 音楽 ----')]
# 効果音は作り直さない（save を一時的に止める）
exec(head.replace("save('","_skip('").replace("def _skip(","def save(").replace("_skip('", "(lambda *a,**k:None)('"))
exec(src[src.index('# ---- 音楽 ----'):src.index('# 城の環境曲')])
d=.5;save('splash',lp(nz(d),8)*env(int(SR*d),.01,.12)+lp(nz(d),40)*env(int(SR*d),.05,.2),.5)
d=.6;f=np.linspace(1200,400,int(SR*d));save('magic',(np.sin(2*np.pi*np.cumsum(f)/SR)+.4*np.sin(2*np.pi*np.cumsum(f*1.5)/SR))*env(int(SR*d),.02,.18),.4)
d=.5;f=np.linspace(200,700,int(SR*d));save('skill',np.sin(2*np.pi*np.cumsum(f)/SR)*env(int(SR*d),.02,.2),.4)
def ambient(name,chords,mel,mk='bell',bed=60,bedg=.25,drip=0,low=1.0,seed=3):
    rs2=np.random.RandomState(seed);L=48;b=np.zeros(L*SR)
    for i in range(4):
        for j,nn in enumerate(chords[i]): put(b,note(N[nn]*low,12.6,'str',.02),i*12,[.9,.6,.5,.4][j])
    for at,nn,dd in mel: put(b,note(N[nn],dd+2,mk),at,.35)
    for _ in range(drip): put(b,note(rs2.choice([1175,1568,1760,2093]),.5,'pluck'),rs2.uniform(0,46),.12)
    w=lp(rs2.uniform(-1,1,L*SR),bed)*(0.5+0.5*np.sin(2*np.pi*np.arange(L*SR)/SR/12))
    b=b/np.abs(b).max()+w/np.abs(w).max()*bedg;save(name,lp(b,3),.55,True)
ambient('music_forest',[('A2','E3','A3','C4'),('F2','C3','F3','A3'),('D2','D3','A3','F4'),('E2','E3','G3','D4')],[(3,'E4',3),(8,'C4',3),(13,'A3',4),(21,'D4',3),(27,'F4',3),(32,'E4',4),(40,'G4',2),(43,'E4',3)],'pluck',90,.4,0,1,4)
ambient('music_dungeon',[('D2','A2','D3','F3'),('C3','G3','C4','E4'),('Bb2','F3','Bb3','D4'),('A2','E3','A3','Cs4')],[(5,'D4',5),(17,'E4',5),(29,'F4',5),(41,'Cs4',5)],'bell',30,.3,26,.5,5)
ambient('music_cathedral',[('D3','A3','D4','F4'),('Bb2','F3','Bb3','D4'),('F2','C3','F3','A3'),('A2','E3','A3','Cs4')],[(0,'D5',4),(6,'A4',4),(12,'Bb4',4),(18,'F4',4),(24,'A4',4),(30,'F4',4),(36,'E4',4),(42,'A4',4)],'bell',200,.08,0,1,6)
ambient('music_forge',[('D2','D3','A3','D4'),('F2','C3','F3','A3'),('G2','D3','G3','Bb3'),('A2','E3','A3','E4')],[(2,'D4',2),(5,'F4',2),(14,'A4',3),(20,'G4',2),(26,'D4',3),(32,'Bb4',3),(38,'A4',2),(44,'E4',3)],'drum',12,.35,0,.5,7)
ambient('music_tomb',[('E2','E3','G3','E4'),('C3','G3','C4','E4'),('A2','E3','A3','C4'),('D2','D3','A3','F4')],[(1,'E4',4),(7,'G4',4),(13,'C4',4),(19,'A4',5),(26,'E4',4),(32,'D4',4),(38,'F4',4),(44,'D4',3)],'bell',120,.3,14,1,8)
