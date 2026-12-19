"""Check that edits changed comments only: strips C/C++ comments (keeping string literals), SQL "--" lines and
Perl/conf "#" comments from HEAD and the working copy, and compares what is left (whitespace-normalised).
Usage: python3 -I comments_only_check.py <repo> <file> [<file> ...]"""
import re,sys,subprocess
repo=sys.argv[1]; files=sys.argv[2:]
def strip(path,b):
    t=b.decode('latin1')
    if path.endswith(('.cpp','.h')):
        # remove comments but keep string/char literals
        out=[];i=0;n=len(t)
        while i<n:
            c=t[i]
            if c in '"\'':
                q=c;j=i+1
                while j<n and t[j]!=q:
                    j+= 2 if t[j]=='\\' else 1
                out.append(t[i:j+1]); i=j+1
            elif t.startswith('//',i):
                j=t.find('\n',i); i=n if j<0 else j
            elif t.startswith('/*',i):
                j=t.find('*/',i+2); i=n if j<0 else j+2; out.append(' ')
            else: out.append(c); i+=1
        t=''.join(out)
    elif path.endswith('.sql'):
        t='\n'.join(l for l in t.split('\n') if not l.lstrip().startswith('--'))
    elif path.endswith(('.pl','.conf')):
        t='\n'.join(re.sub(r'(^|\s)#.*$','',l) if path.endswith('.conf') or l.lstrip().startswith('#') else l for l in t.split('\n'))
    return re.sub(r'\s+',' ',t)
bad=0
for f in files:
    old=subprocess.run(['git','-C',repo,'show','HEAD:'+f],capture_output=True).stdout
    new=open(repo+'/'+f,'rb').read()
    if strip(f,old)!=strip(f,new): print('CODE CHANGED:',f); bad+=1
print('checked',len(files),'files,',bad,'with non-comment changes')
