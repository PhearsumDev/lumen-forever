"""Estimates how wide text is in the game, for the layout tests."""
import re, glob, statistics as st
from PIL import ImageFont
cal={"Show GCD ring":92.1,"Flash when ready":105.3,"Reticle tightens instead":142.3,"Channels empty as they go":166.1,"Flash when a cast lands":142.3,"Red flash if interrupted":139.8,"Show casts on the GCD ring":169.4}
best=None
for f in glob.glob('/usr/share/fonts/truetype/**/*.ttf',recursive=True):
    if not re.search(r'Carlito-Regular|LiberationS\w+-Regular|DejaVuSans(Condensed)?\.ttf|Gelasio\[|CrimsonText-Regular|Lato-Regular|OpenSans\[|Alegreya\w*\[',f): continue
    ft=ImageFont.truetype(f,120)
    rs=[w/ft.getlength(s)*120 for s,w in cal.items()]
    sp=st.pstdev(rs)/st.mean(rs)
    if best is None or sp<best[0]: best=(sp,f,st.mean(rs)/120)
sp,f,k=best; ft=ImageFont.truetype(f,120)
clean=lambda s:re.sub(r'\|c[0-9a-f]{8}|\|r','',s)
W=lambda s,size:ft.getlength(clean(s))*k*size/12
