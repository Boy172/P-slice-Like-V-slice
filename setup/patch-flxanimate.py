import sys
p=sys.argv[1]+'/flxanimate/display/FlxAnimateFilterRenderer.hx'
t=open(p,encoding='utf-8',newline='').read()
if 'Context3DRenderer' in t:
    print('flxanimate ya esta parcheado'); raise SystemExit(0)
t=t.replace('OpenGLRenderer','Context3DRenderer')
start=t.index('var gl = renderer.__gl;',t.index('function graphicstoBitmapData'))
marker='gl.UNSIGNED_BYTE, bmp.image.data);'
end=t.index(marker,start)+len(marker)
body=t[start:end]
t=t[:start]+'if (context.isOpenGL)\n\t\t{\n\t\t'+body+'\n\t\t}'+t[end:]
open(p,'w',encoding='utf-8',newline='').write(t)
print('flxanimate parcheado')
