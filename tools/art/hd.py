"""2倍の細かさの絵を、ゲームの中では「半分の大きさの絵」として出すための入れ物（.ctex）を書く。
get_size() も コマの切り出しも UV も もとの大きさのままなので、置く場所や当たり判定の数字は どこも変えなくてよい。
使い方：hd.save(im,'props/torch') → assets/props/torch.ctex（中身は2倍の絵）と torch.tres（ゲームが読むのは これ）"""
import io,os,struct
from PIL import Image
R=os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
RGB8,RGBA8=4,5
def save(im,name,k=2,quality=None):
    """quality を書くと、少しだけ画質をおとして小さくする（遠景の空など）。書かなければ そのまま"""
    im=im if isinstance(im,Image.Image) else Image.fromarray(im)
    im=im.convert('RGBA');flat=im.getextrema()[3][0]==255
    if flat: im=im.convert('RGB')
    w,h=im.size;assert w<=4096 and h<=4096 and w%k==0 and h%k==0,(name,w,h)
    b=io.BytesIO();im.save(b,'WEBP',**(dict(lossless=True,quality=100,method=6) if quality is None else dict(quality=quality,method=6)));b=b.getvalue()
    p=os.path.join(R,'assets',name+'.ctex')
    with open(p,'wb') as f:
        f.write(b'GST2'+struct.pack('<8I',1,w//k,h//k,0,0xffffffff,0,0,0))
        f.write(struct.pack('<IHHII',2,w,h,0,RGB8 if flat else RGBA8)+struct.pack('<I',len(b))+b)
    # ゲームが読むのは こちら（.ctex のままだと、場面のファイルに Texture2D と書かれて読めなくなるので、.tres で包む）
    open(p[:-5]+'.tres','w').write('[gd_resource type="CompressedTexture2D" format=3]\n\n[resource]\nload_path = "res://assets/%s.ctex"\n'%name)
    return p
def load(name):
    """絵を読みもどす（2倍の絵のまま）。.ctex が無ければ .png を読む"""
    p=os.path.join(R,'assets',name)
    if not os.path.exists(p+'.ctex'): return Image.open(p+'.png')
    return Image.open(io.BytesIO(open(p+'.ctex','rb').read()[56:]))
