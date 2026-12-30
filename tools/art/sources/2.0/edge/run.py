# run.py CLASSDIR SPEC groups... : renders one spec with every layer into media_f; group "dress" is the dragon
import sys,os,re
H=os.path.dirname(os.path.abspath(__file__)); CLS,K,*G=sys.argv[1:]; ROOT=os.environ['ROOT']; os.environ['CLS']=CLS; sys.argv=['x',ROOT,'media_f']
s=open(H+'/make.py',encoding='utf-8').read(); s=s[s.index('import sys,os'):s.index("if __name__=='__main__'")]
exec(s.replace("def go(a):","m.__dict__.update(H=H); exec(compile(open(H+'/final.py',encoding='utf-8').read(),'final.py','exec'),m.__dict__)\ndef go(a):"))
for g in G:
    if g!='dress': go((K,g)); continue
    if K=='WARLOCK_AFFLICTION': m.__dict__.update({k:v for k,v in m.AF.items() if not k.startswith('__') and k!='AF'})
    os.environ['MEDIA']='media_f'; D={'__name__':'dd','os':os}; exec(compile(m.dk(open('dragons3.py',encoding='utf-8').read()) if CLS=='w20' else open('dragons3.py',encoding='utf-8').read(),'dragons3.py','exec'),D)
    if CLS=='w20': D['veil']=D['veil']
    for n in ('hshield','obook'):
        if hasattr(m,n): D[n]=getattr(m,n)
    D['go'](K)
