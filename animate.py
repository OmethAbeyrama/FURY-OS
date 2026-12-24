from pathlib import Path
import math, subprocess, sys
src=Path(__file__).with_name('dragon.svg').read_text()
out=Path(sys.argv[1]); out.mkdir(parents=True,exist_ok=True)
for i in range(24):
    t=2*math.pi*i/24
    s=src.replace('id="dragon"',f'id="dragon" transform="translate(0, {4*math.sin(t):.2f})"')
    s=s.replace('#ff1744', '#ff'+format(int(35+20*(1+math.sin(t))/2),'02x')+'44')
    s=s.replace('fill="#fff1d9"',f'fill="{["#fff1d9","#ff8a42","#ffffff"][i%3]}"')
    tmp=out/'frame.svg'; tmp.write_text(s)
    subprocess.run(['rsvg-convert','-w','800','-h','600','-o',str(out/f'frame-{i:02}.png'),str(tmp)],check=True)
(out/'frame.svg').unlink()
