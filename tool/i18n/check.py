# Çeviri kontrolü: koddaki her L('...') metninin 3 dilde çevirisi var mı, {0} yer tutucuları tutuyor mu?
import os, re, sys, glob
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
from tx import TX
root = os.path.join(here, '..', '..')
CALL = re.compile(r"\bL\('((?:[^'\\\n]|\\.)*)'")
bad = 0
for f in glob.glob(os.path.join(root, 'lib', '*.dart')):
    if f.endswith('i18n.dart'): continue
    src = open(f, encoding='utf-8').read()
    for m in CALL.finditer(src):
        k = m.group(1).replace("\\'", "'").replace('\\n', '\n').replace('\\$', '$')
        if k not in TX:
            print(f'EKSİK ÇEVİRİ: {os.path.basename(f)}: {k!r}'); bad += 1
for k, v in TX.items():
    need = set(re.findall(r'\{(\d+)\}', k))
    for lang, t in zip(['en', 'ru', 'de'], v):
        have = set(re.findall(r'\{(?:d:|i:|dt:)?(\d+)\}', t))
        if not have <= need:
            print(f'FAZLA YER TUTUCU ({lang}): {k!r}'); bad += 1
        missing = need - have
        if missing and k not in ('Deneme için kart ya da ödeme bilgisi istenmez. {0} gün sonra devam etmek istersen {1} ile abone olabilirsin. Abone olmasan da kayıtların silinmez.',):
            print(f'EKSİK YER TUTUCU ({lang}) {sorted(missing)}: {k!r}'); bad += 1
print('Çeviri kontrolü:', 'sorun yok' if not bad else f'{bad} sorun')
sys.exit(1 if bad else 0)
