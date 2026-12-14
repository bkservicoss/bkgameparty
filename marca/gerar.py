# Gera marca/logo.svg e marca/simbolo.svg (identidade do BK Game Party). Uso: python3 marca/gerar.py marca
import math, random
P = {'coral':'#EF4B2C','amarelo':'#F6C23A','azul':'#5DB7E5','roxo':'#5B2E83','verde':'#9CC23A','laranja':'#E47800'}
CORES = [P['coral'],P['amarelo'],P['azul'],P['roxo'],P['verde'],P['laranja']]
def burst(cx, cy, r0, r1a, r1b, n=40, seed=7, confete=True):
    rnd = random.Random(seed); out=[]
    for i in range(n):
        a = (i + rnd.uniform(-.25,.25)) * 2*math.pi/n
        r1 = rnd.uniform(r1a, r1b); ra = r0 + rnd.uniform(0, 18)
        w0 = rnd.uniform(1.5, 4.5); w1 = rnd.uniform(7, 15)  # graus de largura: estreito por dentro, largo por fora
        def pt(r, deg): t = a + math.radians(deg); return f'{cx + r*math.cos(t):.1f},{cy + r*math.sin(t):.1f}'
        k = w0/2 * 0.35; k1 = w1/2 * 0.35
        out.append(f'<polygon points="{pt(ra,-k)} {pt(ra,k)} {pt(r1,k1)} {pt(r1,-k1)}" fill="{CORES[i % 6]}"/>')
    if confete:
        for i in range(26):
            a = rnd.uniform(0, 2*math.pi); r = rnd.uniform(r1a*0.95, min(r1b*1.08, 286)); s = rnd.uniform(9, 17)
            x, y = cx + r*math.cos(a), cy + r*math.sin(a)
            out.append(f'<rect x="{x-s/2:.1f}" y="{y-s/2:.1f}" width="{s:.1f}" height="{s:.1f}" rx="2" fill="{CORES[(i*5) % 6]}" transform="rotate({rnd.uniform(0,90):.0f} {x:.1f} {y:.1f})"/>')
    return ''.join(out)
def baloes(x, y, k=1):
    g=[]
    for dx, dy, c in [(-22,4,P['coral']),(0,-14,P['amarelo']),(22,4,P['azul'])]:
        bx, by = x+dx*k, y+dy*k
        g.append(f'<path d="M{bx:.1f} {by+20*k:.1f} Q{x:.1f} {y+44*k:.1f} {x:.1f} {y+58*k:.1f}" stroke="{P["roxo"]}" stroke-width="{1.6*k:.1f}" fill="none"/>')
        g.append(f'<ellipse cx="{bx:.1f}" cy="{by:.1f}" rx="{13*k:.1f}" ry="{16*k:.1f}" fill="{c}"/><ellipse cx="{bx-4*k:.1f}" cy="{by-6*k:.1f}" rx="{3.5*k:.1f}" ry="{5*k:.1f}" fill="#fff" opacity=".45"/>')
    return ''.join(g)
def pessoa(x, y, k, cor, braco):
    # cabeça, corpo e braços erguidos (silhueta simples)
    h = f'<circle cx="{x}" cy="{y}" r="{9*k}" fill="{cor}"/>'
    b = f'<path d="M{x-14*k} {y+46*k} Q{x-15*k} {y+14*k} {x} {y+12*k} Q{x+15*k} {y+14*k} {x+14*k} {y+46*k} Z" fill="{cor}"/>'
    a = f'<path d="M{x-10*k} {y+18*k} L{x-22*k} {y-14*k*braco}" stroke="{cor}" stroke-width="{7*k}" stroke-linecap="round"/><path d="M{x+10*k} {y+18*k} L{x+22*k} {y-18*k}" stroke="{cor}" stroke-width="{7*k}" stroke-linecap="round"/>'
    return a + b + h
def galera(x, y, k=1):
    return pessoa(x-34*k, y+6*k, k, P['azul'], 1.2) + pessoa(x+34*k, y+6*k, k, P['laranja'], 1) + pessoa(x, y, k*1.1, P['coral'], 1.3)
FONTE = "font-family=\"Montserrat, 'Montserrat ExtraBold', sans-serif\" font-weight=\"800\" font-style=\"italic\""
def logo():
    c = 300
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 600" role="img" aria-label="BK Game Party">'
      + burst(c, c, 190, 238, 282)
      + baloes(c, 168, 1.0)
      + f'<text x="{c}" y="262" text-anchor="middle" {FONTE} font-size="34" letter-spacing="6" fill="{P["roxo"]}">BK</text>'
      + f'<text x="{c}" y="330" text-anchor="middle" {FONTE} font-size="72" fill="{P["coral"]}">GAME</text>'
      + f'<text x="{c}" y="400" text-anchor="middle" {FONTE} font-size="72" fill="{P["roxo"]}">PARTY</text>'
      + galera(c, 434, 0.88)
      + '</svg>')
def simbolo():  # para ícone: explosão + balões + galera, sem texto
    c = 300
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 600">'
      + burst(c, c, 165, 225, 282, n=36, confete=True)
      + baloes(c, 205, 2.3) + galera(c, 360, 1.35) + '</svg>')
import sys, os
d = sys.argv[1]
open(os.path.join(d,'logo.svg'),'w').write(logo())
open(os.path.join(d,'simbolo.svg'),'w').write(simbolo())
